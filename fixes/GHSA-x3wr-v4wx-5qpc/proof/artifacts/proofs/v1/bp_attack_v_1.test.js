'use strict';

require('mocha');
const assert = require('assert');
const expandV1 = require('..');

describe('expand-hash bp_attack_v_1', () => {
  it('does not pollute via __proto__ as a middle segment in a nested object key', () => {
    // Reproduction uses top-level keys only; here the malicious key sits in a
    // nested object and __proto__ is a middle segment ("a.__proto__.pollutedV1"),
    // which reaches the same unguarded walk in set() through recursion.
    const inputV1 = { outer: { 'a.__proto__.pollutedV1': 'v1' } };
    try { expandV1(inputV1); } catch (e) { /* a fix may reject the input */ }
    assert.strictEqual(({}).pollutedV1, undefined, 'Object.prototype must not be polluted');
    assert.strictEqual(Object.prototype.pollutedV1, undefined);
  });
});
