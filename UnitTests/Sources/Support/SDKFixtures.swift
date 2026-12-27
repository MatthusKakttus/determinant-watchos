//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import MatrixRustSDK

func messageContent(_ msgType: MessageType, body: String = "", isEdited: Bool = false) -> TimelineItemContent {
    .msgLike(content: MsgLikeContent(kind: .message(content: MessageContent(msgType: msgType, body: body, isEdited: isEdited, mentions: nil)),
                                      inReplyTo: nil,
                                      threadRoot: nil,
                                      threadSummary: nil))
}

func textContent(_ body: String, isEdited: Bool = false) -> TimelineItemContent {
    messageContent(.text(content: TextMessageContent(body: body, formatted: nil)), body: body, isEdited: isEdited)
}

func msgLike(_ kind: MsgLikeKind) -> TimelineItemContent {
    .msgLike(content: MsgLikeContent(kind: kind, inReplyTo: nil, threadRoot: nil, threadSummary: nil))
}

func profile(_ name: String?, avatarURL: String? = nil) -> ProfileDetails {
    .ready(displayName: name, displayNameAmbiguous: false, avatarUrl: avatarURL, status: nil, call: nil)
}

func remoteLatestEvent(_ content: TimelineItemContent,
                        sender: String = "@bob:example.org",
                        name: String? = "Bob",
                        isOwn: Bool = false,
                        timestamp: UInt64 = 1_700_000_000_000) -> LatestEventValue {
    .remote(timestamp: timestamp, sender: sender, isOwn: isOwn, profile: profile(name), content: content)
}

extension SpaceFilter {
    static func fixture(id: String, name: String = "Space", level: UInt8, descendants: [String], avatarURL: String? = nil) -> SpaceFilter {
        SpaceFilter(spaceRoom: SpaceRoom(roomId: id, canonicalAlias: nil, displayName: name, rawName: name, topic: nil, avatarUrl: avatarURL,
                                         roomType: .space, numJoinedMembers: 1, joinRule: nil, worldReadable: nil, guestCanJoin: false,
                                         isDirect: nil, childrenCount: UInt64(descendants.count), state: .joined, heroes: nil, via: [], isDm: nil),
                    level: level,
                    descendants: descendants)
    }
}
