const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const source = fs.readFileSync('carousel/WallUtils.js', 'utf8');
const utils = {};
vm.runInNewContext(source.replace(/^\.pragma library/, ''), utils);

test('gallery paths preserve spaces, Unicode and inner dots', () => {
  const path = '/walls/夜 sky.v2.JpG';
  assert.equal(utils.baseName(path), '夜 sky.v2.JpG');
  assert.equal(utils.nameNoExt(path), '夜 sky.v2');
  assert.equal(utils.extOf(path), 'JPG');
  assert.equal(utils.extLower(path), 'jpg');
});

test('hidden and extensionless names retain their labels', () => {
  for (const name of ['.hidden', 'cover', '']) {
    assert.equal(utils.nameNoExt(name), name);
    assert.equal(utils.extOf(name), '');
  }
});

test('root and nested group labels', () => {
  assert.equal(utils.groupLabel(''), 'root');
  assert.equal(utils.groupLabel('sky/night'), 'sky/night');
});
