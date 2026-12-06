'use strict';

require('mocha');
const assert = require('assert');
const expandHash = require('..');

describe('bp_attack_c8b2', () => {
  it('Test prototype pollution via constructor.prototype chain', () => {
    // Try to pollute via constructor.prototype
    expandHash({ 'constructor.prototype.polluted2': 'value2' });
    
    // This should not be defined on Object.prototype
    assert.strictEqual(({}).polluted2, undefined, 'constructor.prototype.polluted2 should not pollute Object.prototype');
  });
  
  it('Test pollution via inherited properties', () => {
    // Try with toString which is inherited
    expandHash({ 'toString.polluted3': 'value3' });
    
    // This should not add properties to Object.prototype.toString
    assert.strictEqual(Object.prototype.toString.polluted3, undefined, 'toString.polluted3 should not pollute Object.prototype.toString');
  });
});
