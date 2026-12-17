import http from "node:http";

const PORT = 3080;
const TARGET = "http://127.0.0.1:3081";

const server = http.createServer((req, res) => {
  if (req.url === "/healthz") {
    res.writeHead(200, { "content-type": "text/plain" });
    return res.end("ok");
  }

  const proxyReq = http.request(
    TARGET + req.url,
    {
      method: req.method,
      headers: req.headers,
    },
    (proxyRes) => {
      res.writeHead(proxyRes.statusCode, proxyRes.headers);
      proxyRes.pipe(res);
    }
  );

  proxyReq.on("error", () => {
    if (!res.headersSent) res.writeHead(502);
    res.end("DSH backend unavailable");
  });

  req.pipe(proxyReq);
});

server.on("upgrade", (req, socket, head) => {
  const proxyReq = http.request(TARGET + req.url, {
    method: req.method,
    headers: req.headers,
  });

  proxyReq.on("upgrade", (res, proxySocket, proxyHead) => {
    socket.write(
      `HTTP/1.1 ${res.statusCode} ${res.statusMessage}\r\n`
    );

    for (const [key, value] of Object.entries(res.headers)) {
      socket.write(`${key}: ${value}\r\n`);
    }

    socket.write("\r\n");

    if (proxyHead.length) socket.write(proxyHead);
    if (head.length) proxySocket.write(head);

    proxySocket.pipe(socket);
    socket.pipe(proxySocket);
  });

  proxyReq.on("error", () => socket.destroy());
  proxyReq.end();
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`DSH proxy listening on port ${PORT}`);
});
