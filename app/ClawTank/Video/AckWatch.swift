// A client that can't show the video often never acknowledges a frame. Ticked once a second;
// says when to tell the person at the Mac.

import os

struct AckWatch {
    static let notice = "The client isn't showing the video. "
        + "Try turning off its hardware decoding, or another RDP app"

    /// Seconds in which frames had been sent but the client had acknowledged none.
    private var seconds = 0

    /// True once, after five seconds in which frames were sent, or repeatedly refused (a client
    /// without H.264), and none was acknowledged.
    mutating func tick(sent: UInt64, acknowledged: UInt64, refused: Int = 0) -> Bool {
        guard sent > 0 || refused >= 5, acknowledged == 0 else { return false }
        seconds += 1
        guard seconds == 5 else { return false }
        Logger(subsystem: "dev.clawtank.ClawTank", category: "video").warning(
            "No video frame acknowledged; the client may be unable to decode H.264")
        return true
    }
}
