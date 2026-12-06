'use strict';

require('mocha');
const assert = require('assert');
const expandHash = require('..');

describe('bp_attack_c8b1', () => {
  it('Test prototype pollution via constructor.prototype', () => {
    // This should not pollute Object.prototype
    const result = expandHash({ 'constructor.prototype.polluted': 'value' });
    
    // Check if Object.prototype was polluted
    assert.strictEqual(({}).polluted, undefined, 'constructor.prototype.polluted should not set Object.prototype.polluted');
  });
});
