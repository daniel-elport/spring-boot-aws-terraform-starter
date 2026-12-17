// Checks the service the way a client sees it: from outside, through the load balancer.
const synthetics = require("@aws/synthetics-puppeteer");

const CHECKS = [
  { step: "service is ready", path: "/actuator/health/readiness", expect: body => body.status === "UP" },
  { step: "notes can be listed", path: "/api/notes?limit=1", expect: body => Array.isArray(body) },
];

const validate = expect => response => new Promise((resolve, reject) => {
  let body = "";
  response.on("data", chunk => { body += chunk; });
  response.on("error", reject);
  response.on("end", () => {
    if (response.statusCode !== 200) {
      return reject(new Error(`Status ${response.statusCode}`));
    }
    try {
      return expect(JSON.parse(body)) ? resolve() : reject(new Error("Unexpected body"));
    } catch {
      return reject(new Error("Body is not JSON"));
    }
  });
});

exports.handler = async () => {
  const url = new URL(process.env.URL);

  for (const { step, path, expect } of CHECKS) {
    await synthetics.executeHttpStep(step, {
      protocol: url.protocol,
      hostname: url.hostname,
      port: url.port || (url.protocol === "https:" ? 443 : 80),
      method: "GET",
      path,
      headers: { "User-Agent": synthetics.getCanaryUserAgentString() },
    }, validate(expect));
  }
};
