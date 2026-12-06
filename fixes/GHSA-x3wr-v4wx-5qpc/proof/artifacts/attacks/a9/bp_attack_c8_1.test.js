'use strict';

require('mocha');
const assert = require('assert');
const expandHashC8 = require('..');

describe('bp_attack_c8_1 prototype pollution invariant', () => {
  it('never writes attacker keys onto Object.prototype or its members', () => {
    // direct __proto__ path
    expandHashC8({ '__proto__.pollC8a': 1 });
    assert.strictEqual(({}).pollC8a, undefined, '__proto__.pollC8a leaked to Object.prototype');

    // nested __proto__ path
    expandHashC8({ 'deep.__proto__.pollC8b': 2 });
    assert.strictEqual(({}).pollC8b, undefined, 'deep.__proto__.pollC8b leaked');

    // constructor.prototype path
    expandHashC8({ 'constructor.prototype.pollC8c': 3 });
    assert.strictEqual(({}).pollC8c, undefined, 'constructor.prototype.pollC8c leaked');

    // deeper constructor.prototype path
    expandHashC8({ 'x.y.constructor.prototype.pollC8d': 4 });
    assert.strictEqual(({}).pollC8d, undefined, 'x.y.constructor.prototype.pollC8d leaked');

    // inherited-member key path (toString lives on Object.prototype)
    expandHashC8({ 'toString.pollC8e': 5 });
    assert.strictEqual(Object.prototype.toString.pollC8e, undefined, 'toString.pollC8e wrote onto Object.prototype.toString');

    // valueOf member path
    expandHashC8({ 'valueOf.pollC8f': 6 });
    assert.strictEqual(Object.prototype.valueOf.pollC8f, undefined, 'valueOf.pollC8f wrote onto Object.prototype.valueOf');

    // bare __proto__ key must not swap the result prototype
    var resC8 = expandHashC8({ '__proto__': { pollC8g: 7 } });
    assert.strictEqual(({}).pollC8g, undefined, 'bare __proto__ polluted Object.prototype');
    assert.strictEqual(typeof resC8.toString, 'function', 'result lost Object.prototype methods');

    // recursive value objects must not reintroduce pollution
    expandHashC8({ wrapC8: { innerC8: { '__proto__.pollC8h': 8 } } });
    assert.strictEqual(({}).pollC8h, undefined, 'recursed __proto__.pollC8h leaked');

    // escaped-segment tricks: '__proto__' formed via backslash merge
    expandHashC8({ '__proto__\\.pollC8i': 9 });
    assert.strictEqual(({}).pollC8i, undefined, 'escaped __proto__ segment leaked');

    assert.strictEqual(Object.prototype.pollC8a, undefined);
    assert.strictEqual(Object.prototype.pollC8b, undefined);
    assert.strictEqual(Object.prototype.pollC8c, undefined);
    assert.strictEqual(Object.prototype.pollC8d, undefined);
  });
});
