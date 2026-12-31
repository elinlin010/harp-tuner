import CoreMedia
import Foundation

func buffer(channels: UInt32, interleaved: Bool, rate: Double, frames: Int) -> CMSampleBuffer {
    // Channel 0 = 1,2,3…; channel 1 = -1,-2,-3…
    let bytesPerFrame: UInt32 = interleaved ? 2 * channels : 2
    var asbd = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM,
        mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked | (interleaved ? 0 : kAudioFormatFlagIsNonInterleaved),
        mBytesPerPacket: bytesPerFrame, mFramesPerPacket: 1, mBytesPerFrame: bytesPerFrame,
        mChannelsPerFrame: channels, mBitsPerChannel: 16, mReserved: 0)
    var pcm = [Int16]()
    if interleaved { for f in 0..<frames { for c in 0..<channels { pcm.append(Int16(f + 1) * (c == 0 ? 1 : -1)) } } }
    else { for c in 0..<channels { for f in 0..<frames { pcm.append(Int16(f + 1) * (c == 0 ? 1 : -1)) } } }
    let size = pcm.count * 2
    var block: CMBlockBuffer?
    precondition(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: size, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: size, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == 0)
    precondition(pcm.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: size) } == 0)
    var fd: CMAudioFormatDescription?
    precondition(CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &fd) == 0)
    var sb: CMSampleBuffer?
    precondition(CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: fd!, sampleCount: frames, presentationTimeStamp: .zero, packetDescriptions: nil, sampleBufferOut: &sb) == 0)
    return sb!
}

var failed = false
for (ch, inter, rate) in [(1, true, 44100.0), (1, true, 48000.0), (2, true, 48000.0), (2, false, 48000.0), (4, true, 48000.0)] {
    let got = MicSampleBuffer(buffer(channels: UInt32(ch), interleaved: inter, rate: rate, frames: 1024))
    let samples = got?.data.withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
    let ok = samples == (1...1024).map { Int16($0) } && got?.sampleRate == rate && got?.bitDepth == 16
    print(ok ? "PASS" : "FAIL", "\(ch) channel(s)", inter ? "interleaved" : "separate", rate, samples?.prefix(4) ?? [])
    if !ok { failed = true }
}
exit(failed ? 1 : 0)
