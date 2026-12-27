import assert from 'node:assert/strict';
import { test } from 'node:test';
import { photoPath, storageUrl } from './photo.js';

test('only the photos of the store', () => {
  assert.equal(photoPath('/photos/Products/Images/a.webp'), 'Products/Images/a.webp');
  assert.equal(photoPath('/photos/Brands/caf%C3%A9%20100%25.png'), 'Brands/café 100%.png');
  for (const path of ['/photos/User/Images/Profile/a.png', '/photos/Products/', '/photos/Products/../User/a.png',
    '/photos/Products/%2E%2E/User/a.png', '/photos/%E0%A4%A', '/Products/a.png', '/photos/toString/a.png']) {
    assert.equal(photoPath(path), null, path);
  }
});

test('the address in Storage', () => {
  assert.equal(storageUrl('b', 'Brands/a b.png'), 'https://firebasestorage.googleapis.com/v0/b/b/o/Brands%2Fa%20b.png?alt=media');
});
