import Flutter
//import UIKit
import AVFoundation
import Dispatch
import AVFAudio
enum AudioFormat : Int { case ENCODING_PCM_8BIT=3, ENCODING_PCM_16BIT=2 }
enum ChannelConfig : Int { case CHANNEL_IN_MONO=16	, CHANNEL_IN_STEREO=12 }
enum AudioSource : Int { case DEFAULT }

public class MicStreamPlugin: NSObject, FlutterStreamHandler, FlutterPlugin, AVCaptureAudioDataOutputSampleBufferDelegate {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterEventChannel(name:"aaron.code.com/mic_stream", binaryMessenger: registrar.messenger())
        let methodChannel = FlutterMethodChannel(name: "aaron.code.com/mic_stream_method_channel", binaryMessenger: registrar.messenger())
        let instance = MicStreamPlugin()
        channel.setStreamHandler(instance);
        registrar.addMethodCallDelegate(instance, channel: methodChannel)
    }

    let isRecording:Bool = false;
    var CHANNEL_CONFIG:ChannelConfig = ChannelConfig.CHANNEL_IN_MONO;
    var SAMPLE_RATE:Int = 44100; // this is the sample rate the user wants
    var actualSampleRate:Float64?; // this is the actual hardware sample rate the device is using
    var AUDIO_FORMAT:AudioFormat = AudioFormat.ENCODING_PCM_16BIT; // this is the encoding/bit-depth the user wants
    var actualBitDepth:UInt32?; // this is the actual hardware bit-depth
    var AUDIO_SOURCE:AudioSource = AudioSource.DEFAULT;
    var BUFFER_SIZE = 4096;
    // Read and written on the main thread only (onListen/onCancel run there,
    // and captureOutput hops to main before touching it).
    var eventSink:FlutterEventSink?;
    var session : AVCaptureSession?
    var audioSession: AVAudioSession?
    var oldAudioSessionCategory: AVAudioSession.Category?
    // Harpie patch: restore the whole session setup on stop, not only the
    // category (the original left .measurement mode behind).
    var oldAudioSessionMode: AVAudioSession.Mode?
    var oldAudioSessionOptions: AVAudioSession.CategoryOptions = []
    // Harpie patch: AVCaptureSession start/stop run here, in order, off the
    // main thread (Apple: startRunning() blocks; don't call it on main).
    private let sessionQueue = DispatchQueue(label: "aaron.code.com/mic_stream.session")
    // Harpie patch: sample buffers MUST be delivered on a serial queue. The
    // original code passed DispatchQueue.global() (concurrent), so buffers
    // could be processed on several threads at once, racing on this object
    // and calling the Flutter event sink concurrently from background threads.
    private let sampleQueue = DispatchQueue(label: "aaron.code.com/mic_stream.samples")

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
            case "getSampleRate":
                result(self.actualSampleRate)//call the actual sample rate
                break;
            case "getBitDepth":
                result(self.actualBitDepth)
                break;
            case "getBufferSize":
                // Harpie patch: audioSession is nil until capture starts.
                guard let audioSession = self.audioSession else {
                    result(nil)
                    break
                }
                result(Int(audioSession.ioBufferDuration*audioSession.sampleRate))//calculate the true buffer size
                break;
            case "clean":
                _ = onCancel(withArguments: nil)
                result(nil)
                break;
            default:
                result(FlutterMethodNotImplemented)
        }
    }
    
    public func onCancel(withArguments arguments:Any?) -> FlutterError?  {
        // Harpie patch: drop the sink first so buffers still in flight are
        // discarded, then stop the session on its queue.
        self.eventSink = nil
        stopSession()
        // Restore the category after the session has stopped (queued behind
        // the stop), as the original did synchronously. Back on main, and
        // only if no new capture started meanwhile: restoring .playback
        // under a running capture would cut its input.
        if let category = oldAudioSessionCategory, let audioSession = self.audioSession {
            let mode = oldAudioSessionMode ?? .default
            let options = oldAudioSessionOptions
            sessionQueue.async {
                DispatchQueue.main.async {
                    guard self.session == nil else { return }
                    try? audioSession.setCategory(category, mode: mode, options: options)
                }
            }
        }
        return nil
    }

    private func stopSession() {
        guard let old = self.session else { return }
        self.session = nil
        sessionQueue.async {
            old.stopRunning()
        }
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        if (isRecording) {
            return nil;
        }
    
        let config = arguments as! [Int?]
        switch config.count {
            case 4:
                AUDIO_FORMAT = AudioFormat(rawValue:config[3]!)!;
                if(AUDIO_FORMAT != AudioFormat.ENCODING_PCM_16BIT) {
                    events(FlutterError(code: "-3", message: "Currently only AudioFormat ENCODING_PCM_16BIT is supported", details:nil))
                    return nil
                }
                fallthrough
            case 3:
                CHANNEL_CONFIG = ChannelConfig(rawValue:config[2]!)!;
                if(CHANNEL_CONFIG != ChannelConfig.CHANNEL_IN_MONO) {
                    events(FlutterError(code: "-3", message: "Currently only ChannelConfig CHANNEL_IN_MONO is supported", details:nil))
                    return nil
                }
                fallthrough
            case 2:
                SAMPLE_RATE = config[1]!;
                if(SAMPLE_RATE<8000 || SAMPLE_RATE>48000) {
                    events(FlutterError(code: "-3", message: "iPhone only sample rates between 8000 and 48000 are supported", details:nil))
                    return nil
                }
                fallthrough
            case 1:
                AUDIO_SOURCE = AudioSource(rawValue:config[0]!)!;
                if(AUDIO_SOURCE != AudioSource.DEFAULT) {
                    events(FlutterError(code: "-3", message: "Currently only default AUDIO_SOURCE (id: 0) is supported", details:nil))
                    return nil
                }
            default:
                events(FlutterError(code: "-3", message: "At least one argument (AudioSource) must be provided ", details:nil))
                return nil
        }
        self.eventSink = events;
        startCapture();
        return nil;
    }
    
    func startCapture() {
    
        // Harpie patch: a second onListen without onCancel must not leave the
        // previous session running.
        stopSession()
        if let audioCaptureDevice : AVCaptureDevice = AVCaptureDevice.default(for:AVMediaType.audio) {

            let session = AVCaptureSession()
            let audioSession = AVAudioSession.sharedInstance()
            self.session = session
            self.audioSession = audioSession
            var locked = false
            defer {
                if locked { audioCaptureDevice.unlockForConfiguration() }
            }
            do {
                //magic word
                //This will allow developers to specify sample rates, etc.
                try session.automaticallyConfiguresApplicationAudioSession = false
                
                try audioCaptureDevice.lockForConfiguration()
                locked = true

                // Remember the app's own setup (audioplayers' .playback), not
                // ours from a previous start whose restore hasn't run yet.
                if audioSession.category != .playAndRecord {
                    oldAudioSessionCategory = audioSession.category
                    oldAudioSessionMode = audioSession.mode
                    oldAudioSessionOptions = audioSession.categoryOptions
                }

                // Harpie patch: .playAndRecord, not .record. The record
                // category silences all playback, so a string's reference
                // tone played while the tuner listens made no sound on iOS.
                // .defaultToSpeaker: playAndRecord otherwise routes output to
                // the quiet earpiece. .allowBluetoothA2DP: tones still reach
                // Bluetooth headphones, while the built-in mic keeps
                // listening (no HFP, which would switch to the headset mic).
                // .measurement keeps the input free of voice processing.
                try audioSession.setCategory(
                    .playAndRecord,
                    mode: .measurement,
                    options: [.defaultToSpeaker, .allowBluetoothA2DP])

                try audioSession.setPreferredSampleRate(Double(SAMPLE_RATE))

                //Calculate the time required for BufferSize
                let preferredIOBufferDuration: TimeInterval = 1.0 / audioSession.sampleRate * Double(self.BUFFER_SIZE)
                try audioSession.setPreferredIOBufferDuration(Double(preferredIOBufferDuration))

                //it does not seem like this is working
                //let numChannels = CHANNEL_CONFIG == ChannelConfig.CHANNEL_IN_MONO ? 1 : 2
                //try audioSession.setPreferredInputNumberOfChannels(1)


                // print("this is the session sample rate: \(audioSession.sampleRate)")
                // print("this is the session preferred sample rate: \(audioSession.preferredSampleRate)")
                // print("this is the session preferred IOBufferDuration: \(audioSession.preferredIOBufferDuration)")
                // print("this is the session IOBufferDuration: \(audioSession.ioBufferDuration)")
                // print("this is the session preferred input number of channels: \(audioSession.preferredInputNumberOfChannels)")
                // print("this is the session input number of channels: \(audioSession.inputNumberOfChannels)")

                try audioSession.setActive(true)
                
                
                let audioInput = try AVCaptureDeviceInput(device: audioCaptureDevice)
                
                
                audioCaptureDevice.unlockForConfiguration()
                locked = false

                if(session.canAddInput(audioInput)){
                    session.addInput(audioInput)
                }
                
                // neither does setting AVLinearPCMBitDepthKey on audioOutput.audioSettings (unavailable on iOS)
                // 99% sure it's not possible to set streaming sample rate/bitrate
                // try AVAudioSession.sharedInstance().setPreferredOutputNumberOfChannels(numChannels)
                
                let audioOutput = AVCaptureAudioDataOutput()
                audioOutput.setSampleBufferDelegate(self, queue: sampleQueue)
              
                if(session.canAddOutput(audioOutput)){
                    session.addOutput(audioOutput)
                }

                sessionQueue.async {
                    session.startRunning()
                }
            } catch let e {
                // print("Error encountered starting audio capture, see details for more information.")
                // print(e)
                
                // Harpie patch: details must be codec-encodable; passing the raw
                // Swift Error made the standard codec raise an exception.
                self.session = nil
                self.eventSink?(FlutterError(code: "-3", message: "Error encountered starting audio capture, see details for more information.", details:e.localizedDescription))
            }
        }
    }
    
    public func captureOutput(_            output      : AVCaptureOutput,
                   didOutput    sampleBuffer: CMSampleBuffer,
                   from         connection  : AVCaptureConnection) {	

        var buffer: CMBlockBuffer? = nil
        let numChannels:UInt32 = self.CHANNEL_CONFIG == ChannelConfig.CHANNEL_IN_MONO ? 1 : 2;
        let audioBuffer = AudioBuffer(mNumberChannels: numChannels, mDataByteSize: 0, mData: nil)
        var audioBufferList = AudioBufferList(mNumberBuffers: 1,
                                          mBuffers: audioBuffer)
        
        CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            sampleBuffer,
            bufferListSizeNeededOut: nil,
            bufferListOut: &audioBufferList,
            bufferListSize: MemoryLayout<AudioBufferList>.size(ofValue: audioBufferList),
            blockBufferAllocator: nil,
            blockBufferMemoryAllocator: nil,
            flags: UInt32(kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment),
            blockBufferOut: &buffer
        )

        if(audioBufferList.mBuffers.mData == nil) {
            return
        }
        
        var sampleRate: Float64? = nil
        var bitDepth: UInt32? = nil
        if let fd = CMSampleBufferGetFormatDescription(sampleBuffer),
           let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(fd) {
            sampleRate = asbd.pointee.mSampleRate
            bitDepth = asbd.pointee.mBitsPerChannel
        }
        // Harpie patch: copy the samples. The original wrapped the block
        // buffer's memory without copying (bytesNoCopy), and `buffer` is
        // released when this function returns.
        let data = Data(bytes: audioBufferList.mBuffers.mData!, count: Int(audioBufferList.mBuffers.mDataByteSize))

        // Harpie patch: Flutter platform channels must be used from the main
        // (platform) thread. The original called the sink straight from the
        // capture queue (and force-unwrapped it).
        DispatchQueue.main.async {
            if self.actualSampleRate == nil, let sampleRate = sampleRate {
                self.actualSampleRate = sampleRate
                self.actualBitDepth = bitDepth
            }
            self.eventSink?(FlutterStandardTypedData(bytes: data))
        }
    }
}
