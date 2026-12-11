const records = [];
for (const [label, title] of [
  ['target', 'Restricted isometry constants where <i>0 < p ≤ 1</i> sparse recovery can fail'],
  ['control', 'Restricted isometry constants where <i>0 to p ≤ 1</i> sparse recovery can fail']
]) {
  const item = new Zotero.Item('book');
  item.setField('title', title);
  await item.saveTx();
  records.push({label, id: item.id, key: item.key, title: item.getField('title')});
}
return JSON.stringify({version: Zotero.version, records});
