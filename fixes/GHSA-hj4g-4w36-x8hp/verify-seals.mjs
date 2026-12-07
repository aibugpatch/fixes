#!/usr/bin/env node
// verify-seals.mjs: checks every box run's arrival seal in this fix folder (Node 18 or newer, no packages).
//   node verify-seals.mjs [folder]
// For each proof/artifacts/results/<run>.seal.json: (1) the seal names proof/seal-key.pub and its ed25519 signature covers
// the seal (every member but sig_b64, keys sorted at every level, no spaces); (2) <run>.result.json hashes to the sealed
// result_sha256; (3) every log and report that result names (its "files") hashes to the sha256 it gives.
import { createHash, createPublicKey, verify } from "node:crypto";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
const dir = process.argv[2] ?? ".";
const results = join(dir, "proof", "artifacts", "results");
const pub = createPublicKey(readFileSync(join(dir, "proof", "seal-key.pub"), "utf8"));
const sha = (b) => createHash("sha256").update(b).digest("hex");
const keyId = sha(pub.export({ format: "der", type: "spki" }).subarray(-32));
const canonical = (v) => Array.isArray(v) ? "[" + v.map(canonical).join(",") + "]"
  : v && typeof v === "object" ? "{" + Object.keys(v).sort().map((k) => JSON.stringify(k) + ":" + canonical(v[k])).join(",") + "}" : JSON.stringify(v);
let good = 0, bad = 0;
for (const n of readdirSync(results).filter((f) => f.endsWith(".seal.json")).sort()) {
  const run = n.slice(0, -".seal.json".length), why = [];
  let seal = null;
  try { seal = JSON.parse(readFileSync(join(results, n), "utf8")); } catch { why.push("the seal is not JSON"); }
  if (seal) {
    const { sig_b64, ...rest } = seal;
    if (seal.key_fingerprint !== keyId) why.push("sealed by another key than proof/seal-key.pub");
    else { let ok = false; try { ok = verify(null, Buffer.from(canonical(rest)), pub, Buffer.from(String(sig_b64), "base64")); } catch { ok = false; } if (!ok) why.push("the signature does not match the seal"); }
    const rf = join(results, run + ".result.json");
    if (!existsSync(rf)) why.push("no result.json");
    else {
      const raw = readFileSync(rf);
      if (sha(raw) !== seal.result_sha256) why.push("result.json is not the sealed one");
      let files = {};
      try { files = JSON.parse(raw.toString("utf8")).files ?? {}; } catch { why.push("result.json is not JSON"); }
      for (const [p, h] of Object.entries(files)) {
        const f = join(results, run, p);
        if (!existsSync(f)) why.push(p + " is missing");
        else if (sha(readFileSync(f)) !== h) why.push(p + " is not the one the sealed result names");
      }
    }
  }
  if (why.length) { bad++; console.log("BAD  " + run + ": " + why.join("; ")); } else { good++; console.log("ok   " + run + (seal.signed_by ? " (sealed by " + seal.signed_by + " at " + seal.signed_at + ")" : "")); }
}
console.log(good + " seals good, " + bad + " bad");
process.exit(bad || !good ? 1 : 0);
