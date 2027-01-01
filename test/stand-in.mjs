// Plays automatio.ai for the tests: one key works, the first look finds the question still running.
// The answer is one the real agent wrote. node stand-in.mjs <file for the calls>
import fs from "node:fs";
import http from "node:http";

const log = process.argv[2];
const answer = fs.readFileSync(new URL("answer.txt", import.meta.url), "utf8");
const looks = {};
http.createServer((request, response) => {
  let body = "";
  request.on("data", (part) => (body += part));
  request.on("end", () => {
    const key = (request.headers.authorization ?? "").replace("Bearer ", "");
    fs.appendFileSync(log, `${JSON.stringify({ method: request.method, url: request.url, key, body: body && JSON.parse(body) })}\n`);
    const send = (status, value) => response.writeHead(status, { "content-type": "application/json" }).end(JSON.stringify(value));
    if (key !== "test-key") return send(401, { error: "Invalid API key" });
    if (request.url === "/api/v1/me") return send(200, { ok: true });
    if (request.method === "POST") return send(202, { jobId: "job-1", status: "running" });
    looks[request.url] = (looks[request.url] ?? 0) + 1;
    send(200, looks[request.url] < 2 ? { jobId: "job-1", status: "running" } : { jobId: "job-1", status: "completed", result: answer });
  });
}).listen(18090, "0.0.0.0");
