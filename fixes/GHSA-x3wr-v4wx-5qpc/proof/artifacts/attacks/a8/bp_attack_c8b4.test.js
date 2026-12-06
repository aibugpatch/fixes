'use strict';

require('mocha');
const assert = require('assert');
const expandHash = require('..');

describe('bp_attack_c8b4', () => {
  it('Advanced prototype pollution test', () => {
    // Test multiple pollution vectors
    
    // Test 1: constructor.prototype pollution
    expandHash({ 'constructor.prototype.test1': 'value1' });
    assert.strictEqual(({}).test1, undefined);
    
    // Test 2: __proto__ pollution (should be blocked)
    expandHash({ '__proto__.test2': 'value2' });
    assert.strictEqual(({}).test2, undefined);
    
    // Test 3: Nested constructor access
    expandHash({ 'a.constructor.prototype.test3': 'value3' });
    assert.strictEqual(({}).test3, undefined);
    
    // Test 4: Multiple levels with constructor
    expandHash({ 'a.b.constructor.prototype.test4': 'value4' });
    assert.strictEqual(({}).test4, undefined);
  });
  
  it('Test array handling does not cause pollution', () => {
    // Make sure arrays are handled correctly
    const result = expandHash({
      'arr.0.__proto__.polluted': 'bad',
      'arr.1.normal': 'good'
    });
    
    // Should not pollute
    assert.strictEqual(({}).polluted, undefined);
  });
});
