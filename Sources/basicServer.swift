#if os(Windows)
#error("Not usable on Windows")
#endif

#if os(Linux)
import Glibc // Linux
#else
import Darwin // macOS
#endif

// Language Reference: https://docs.swift.org/swift-book/documentation/the-swift-programming-language/thebasics

func run(port: UInt16 = 8080) {
    // Socket Man Page
    // https://man7.org/linux/man-pages/man2/socket.2.html
    let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    // sockaddr_in
    // https://www.gta.ufrj.br/ensino/eel878/sockets/sockaddr_inman.html
    var addr = sockaddr_in()
    // Family IPv4
    addr.sin_family = sa_family_t(AF_INET)
    // port in bigEndian
    addr.sin_port   = in_port_t(port.bigEndian)
    // accepts any in address in bigEndian
    addr.sin_addr   = in_addr(s_addr: INADDR_ANY.bigEndian)
    // Unsafe pointer needed to use addr pointer from C "safely"
    // https://developer.apple.com/documentation/swift/unsafepointer
    withUnsafePointer(to: &addr) {
        // Takes first arg (addr) and passes it to the closure to bind
        // https://developer.apple.com/documentation/swift/unsafepointer/withmemoryrebound(to:capacity:_:)
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            // binds uses socket, sockaddr_in, and the size of sockaddr_in 
            // https://man7.org/linux/man-pages/man2/bind.2.html 
            _ = bind(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            // For reference _  = func() simply calls the function and does nothing with the returning value
            // This is used when the side effect of a function is wanted not the value from it
        }
    }
    // SOMAXCONN specifies how many clients can queue without the server accepting conenctions, can also use custom number or 1024 
    // https://www.ibm.com/docs/en/zos/2.4.0?topic=statements-somaxconn-statement
    // Takes binded socket and listens
    // https://man7.org/linux/man-pages/man2/listen.2.html
    _ = listen(s, SOMAXCONN)

    print("listening on 0.0.0.0:\(port)")
    // Listens until interrupt
    while true {
        // Accepts connection from socket
        // https://man7.org/linux/man-pages/man2/accept.2.html
        let c = accept(s, nil, nil)          // ignore request entirely
        // if request returns a negative integer fails and skips this iteration of the loop
        if c < 0 { continue }
        // Body to write
        let body = "Hello from Swift!\nMake me better\n"
        // Basic HTTP/1.1 header
        let header  = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n"
        // Writes header and body to socket (c) and then closes connection
        // https://man7.org/linux/man-pages/man2/write.2.html
        // withCString provides a string pointer to the given closure (in this case write)
        // https://developer.apple.com/documentation/swift/string/withcstring(_:)
        _ = header.withCString { write(c, $0, strlen($0)) }
        _ = body.withCString { write(c, $0, strlen($0)) }
        // closes connection after write
        // https://man7.org/linux/man-pages/man2/close.2.html
        _ = close(c)
    }
}

run()
