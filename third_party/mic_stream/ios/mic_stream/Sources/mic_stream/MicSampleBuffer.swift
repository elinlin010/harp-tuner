import CoreMedia
import Foundation

/// Harpie patch: one capture buffer as the mono samples the app expects, with
/// the format they really have.
///
/// The original read every buffer as mono. From a two-channel input (such as an
/// external stereo mic) left and right samples were taken for consecutive ones,
/// so every note read an octave low; and with one buffer per channel, reading
/// failed and nothing was heard.
struct MicSampleBuffer {
    let data: Data
    let sampleRate: Float64
    let bitDepth: UInt32

    init?(_ sampleBuffer: CMSampleBuffer) {
        guard let description = CMSampleBufferGetFormatDescription(sampleBuffer),
              let format = CMAudioFormatDescriptionGetStreamBasicDescription(description)?.pointee,
              let samples = try? sampleBuffer.withAudioBufferList(
                flags: .audioBufferListAssure16ByteAlignment,
                body: { list, _ in list.first.flatMap(MicSampleBuffer.firstChannel) })
        else { return nil }
        data = samples
        sampleRate = format.mSampleRate
        bitDepth = format.mBitsPerChannel
    }

    /// A copy of the first channel (16-bit samples). Not a mix of all
    /// channels: the mics sit centimetres apart, so mixing them can cancel a
    /// high string's fundamental.
    private static func firstChannel(of buffer: AudioBuffer) -> Data? {
        guard let bytes = buffer.mData else { return nil }
        let channels = Int(buffer.mNumberChannels)
        if channels <= 1 {
            return Data(bytes: bytes, count: Int(buffer.mDataByteSize))
        }
        let frames = Int(buffer.mDataByteSize) / (channels * MemoryLayout<Int16>.size)
        let samples = bytes.assumingMemoryBound(to: Int16.self)
        let mono = (0..<frames).map { samples[$0 * channels] }
        return mono.withUnsafeBytes { Data($0) }
    }
}
