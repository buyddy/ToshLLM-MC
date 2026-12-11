// ToshLLM - run LLMs locally on Intel Macs with AMD GPUs
// Copyright (C) 2026 Engelbert Delgado <engeldlgado@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import Darwin
import Foundation

/// Lifecycle of the persistent Whisper service. It mirrors `ServerController.State`
/// so the voice tab can offer the same start/stop affordances as the LLM engines:
/// the model loads once and stays ready, with or without work queued.
enum WhisperServiceState: Equatable {
    case stopped
    case starting
    case running
    case failed(String)

    /// Up and holding the model: ready for the next job.
    var isReady: Bool {
        if case .running = self { return true }
        return false
    }

    /// Loading: the process is up but the port is not answering yet.
    var isStarting: Bool {
        if case .starting = self { return true }
        return false
    }

    /// Occupied by a launch or a running service; the stop button stays available.
    var isActive: Bool { isReady || isStarting }
}

/// The Mac's addresses on the local network, used to show a reachable endpoint.
enum LocalNetworkAddress {
    /// The primary non-loopback IPv4 address, preferring a private LAN range so a
    /// VPN or virtual interface is not mistaken for the network other machines use.
    static func primaryIPv4() -> String? {
        var interfaceAddress: UnsafeMutablePointer<ifaddrs>? = nil
        guard getifaddrs(&interfaceAddress) == 0, let first = interfaceAddress else { return nil }
        defer { freeifaddrs(interfaceAddress) }

        var best: String? = nil
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            cursor = current.pointee.ifa_next
            guard let address = current.pointee.ifa_addr,
                  address.pointee.sa_family == AF_INET else { continue }
            let name = String(cString: current.pointee.ifa_name)
            if Self.isVirtualInterface(name) { continue }
            guard let ip = Self.ipv4(of: address), !ip.hasPrefix("127."), !ip.isEmpty else { continue }
            if best == nil {
                best = ip
            } else if Self.isPrivateLAN(ip), !(best.map(Self.isPrivateLAN) ?? false) {
                best = ip
            }
        }
        return best
    }

    /// RFC1918 ranges, so the endpoint shown is the one a neighbour can reach.
    static func isPrivateLAN(_ ip: String) -> Bool {
        let octets = ip.split(separator: ".").compactMap { UInt8($0) }
        guard octets.count == 4 else { return false }
        switch (octets[0], octets[1]) {
        case (10, _): return true
        case (172, let second) where second >= 16 && second <= 31: return true
        case (192, 168): return true
        default: return false
        }
    }

    /// Tunnel, link-local and bridge interfaces are never the LAN route we advertise.
    static func isVirtualInterface(_ name: String) -> Bool {
        for prefix in ["utun", "awdl", "llw", "bridge", "gif", "stf", "anpi", "lo"] where name.hasPrefix(prefix) {
            return true
        }
        return false
    }

    private static func ipv4(of address: UnsafePointer<sockaddr>) -> String? {
        var endpoint = address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }
        var host = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        guard inet_ntop(AF_INET, &endpoint.sin_addr, &host, socklen_t(INET_ADDRSTRLEN)) != nil else {
            return nil
        }
        return String(cString: host)
    }
}
