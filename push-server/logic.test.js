'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { position, alerte, message, label } = require('./logic');

const t = (statut, numero) => ({ statut, numero, prefixe: 'E', serviceNom: 'Passeport' });

test('position suit la liste attente', () => {
  assert.strictEqual(position(t('en_attente', 7), [5, 6, 7]), 3);
  assert.strictEqual(position(t('en_attente', 9), [5, 6, 7]), 0);
  assert.strictEqual(position(t('appele', 5), [5]), 0);
});

test('alerte : approche à 3 ou moins, appele quand appelé', () => {
  assert.strictEqual(alerte(t('en_attente', 8), [5, 6, 7, 8]), null);
  assert.strictEqual(alerte(t('en_attente', 7), [5, 6, 7, 8]), 'approche');
  assert.strictEqual(alerte(t('appele', 7), []), 'appele');
  assert.strictEqual(alerte(t('en_service', 7), [7]), null);
  assert.strictEqual(alerte({ ...t('appele', 7), demo: true }, []), null);
});

test('message dans la langue, français par défaut', () => {
  assert.strictEqual(label(t('appele', 41)), 'E-041');
  assert.match(message('approche', t('en_attente', 5), [5], 'fr').body, /Vous êtes le prochain/);
  assert.match(message('approche', t('en_attente', 6), [5, 6], 'xx').body, /Plus que 1 personne avant/);
  assert.strictEqual(message('appele', t('appele', 5), [], 'ar').title, 'حان دورك!');
  assert.match(message('appele', { ...t('appele', 5), guichetNom: 'Guichet 2' }, [], 'en').body, /Guichet 2/);
});
