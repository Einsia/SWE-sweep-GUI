const stamp = Date.now();
const records = [];
for (const suffix of ['A', 'B']) {
  const parent = new Zotero.Collection();
  parent.name = `OFF0095825Parent${suffix}-${stamp}`;
  parent.libraryID = Zotero.Libraries.userLibraryID;
  await parent.saveTx();
  const child = new Zotero.Collection();
  child.name = `OFF0095825Match${suffix}-${stamp}`;
  child.libraryID = parent.libraryID;
  child.parentID = parent.id;
  await child.saveTx();
  records.push({suffix, parentID: parent.id, parentKey: parent.key,
    parentName: parent.name, childID: child.id, childKey: child.key,
    childName: child.name});
}
return JSON.stringify({version: Zotero.version, records});
