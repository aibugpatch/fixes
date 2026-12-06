// expand() must never modify Object.prototype, built-ins, or any object's prototype, whatever the keys.
'use strict';
const assert = require('assert');
const expand = require('..');

describe('expand-hash prototype pollution', function() {
  it('poc_ghsa_x3wr_v4wx_5qpc_2', function() {
    const inputs = [
      '{"__proto__.pocA":1}',
      '{"constructor.prototype.pocB":2}',
      '{"toString.pocC":3}',
      '{"x":{"__proto__.pocD":4}}',
      '{"__proto__":{"pocE":5}}'
    ];
    const results = [];
    try {
      for (const s of inputs) {
        try { results.push(expand(JSON.parse(s))); } catch (e) { /* rejection is fine */ }
      }
      assert.strictEqual({}.pocA, undefined);
      assert.strictEqual({}.pocB, undefined);
      assert.strictEqual(Object.prototype.toString.pocC, undefined);
      assert.strictEqual({}.pocD, undefined);
      for (const r of results) {
        assert.ok(Object.getPrototypeOf(r) === Object.prototype, 'result prototype changed');
      }
    } finally {
      delete Object.prototype.pocA; delete Object.prototype.pocB;
      delete Object.prototype.toString.pocC; delete Object.prototype.pocD;
    }
  });
});
