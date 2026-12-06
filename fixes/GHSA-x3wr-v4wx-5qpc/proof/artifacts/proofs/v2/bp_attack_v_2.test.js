'use strict';

require('mocha');
const assert = require('assert');
const expandV2 = require('..');

describe('expand-hash bp_attack_v_2', () => {
  it('does not pollute via constructor.prototype key inside an array item', () => {
    // Reproduction uses plain objects only; here the malicious key is carried
    // by an object inside an array, which expand() reaches through array recursion.
    const inputV2 = [{ 'constructor.prototype.pollutedV2': 'v2' }];
    try { expandV2(inputV2); } catch (e) { /* a fix may reject the input */ }
    assert.strictEqual(({}).pollutedV2, undefined, 'Object.prototype must not be polluted');
    assert.strictEqual(Object.prototype.pollutedV2, undefined);
  });
});
