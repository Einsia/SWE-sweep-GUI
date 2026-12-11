// Run in Zotero's Tools > Developer > Run JavaScript with async enabled.
const parent = new Zotero.Item("book");
parent.setField("title", "QA note parent");
await parent.saveTx();

const child = new Zotero.Item("note");
child.parentID = parent.id;
child.setNote("<p>QA child note</p>");
await child.saveTx();

const standalone = new Zotero.Item("note");
standalone.setNote("<p>QA edit note</p>");
await standalone.saveTx();

return JSON.stringify({
  parent: { id: parent.id, key: parent.key },
  child: { id: child.id, key: child.key },
  standalone: { id: standalone.id, key: standalone.key }
});
