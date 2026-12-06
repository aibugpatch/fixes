'use strict';

require('mocha');
const assert = require('assert');
const expandV3 = require('..');

describe('expand-hash bp_attack_v_3', () => {
  it('does not write onto inherited built-ins reached via inherited-property segments', () => {
    // Reproduction checks "toString.x"; this variant uses another inherited
    // property path ("hasOwnProperty") and a JSON-parsed payload, reaching the
    // same inherited read + write in set().
    const inputV3 = JSON.parse('{"hasOwnProperty.pollutedV3":"v3"}');
    try { expandV3(inputV3); } catch (e) { /* a fix may reject the input */ }
    assert.strictEqual(Object.prototype.hasOwnProperty.pollutedV3, undefined,
      'must not write a property on the shared built-in hasOwnProperty');
    assert.strictEqual(({}).pollutedV3, undefined);
  });
});
