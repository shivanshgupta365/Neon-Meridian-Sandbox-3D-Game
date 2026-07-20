import { readdir, readFile, writeFile, mkdir } from 'node:fs/promises';
import path from 'node:path';

const root = process.cwd();

async function walk(directory) {
  const entries = await readdir(directory, { withFileTypes: true });
  const files = [];
  for (const entry of entries) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) files.push(...await walk(absolute));
    else if (entry.isFile() && entry.name.toLowerCase().endsWith('.glb')) files.push(absolute);
  }
  return files;
}

function classify(relativePath) {
  const lower = relativePath.toLowerCase();
  const filename = path.basename(lower, '.glb');
  if (lower.includes('blaster')) return 'weapon';
  if (lower.includes('car-kit')) return /wheel|debris|box/.test(filename) ? 'vehicleProp' : 'vehicle';
  if (/road|intersection|crossroad|bridge|tunnel/.test(filename)) return 'road';
  if (/building|house|tower|roof|wall|door|window|stairs|floor/.test(filename)) return 'building';
  if (/tree|bush|plant|grass|flower|hedge|rock/.test(filename)) return 'nature';
  if (/character|person|human/.test(filename)) return 'character';
  return 'prop';
}

function cityTags(relativePath, category) {
  const lower = relativePath.toLowerCase();
  if (category === 'vehicle' || category === 'road' || category === 'weapon') return ['veridia', 'vice_bay', 'ironwood'];
  if (lower.includes('retro')) return ['vice_bay', 'ironwood'];
  if (lower.includes('modular')) return ['ironwood'];
  if (lower.includes('commercial')) return ['veridia', 'vice_bay', 'ironwood'];
  if (lower.includes('suburban')) return ['veridia', 'vice_bay'];
  return ['veridia', 'vice_bay', 'ironwood'];
}

function spawnRoles(category, filename) {
  if (category === 'vehicle') return ['traffic', 'parked', 'garage', 'mission'];
  if (category === 'vehicleProp') return ['repair', 'debris', 'workshop'];
  if (category === 'road') return ['roadGraph', 'intersection', 'travelLink'];
  if (category === 'building') return ['districtLot', 'missionLocation', 'shopExterior'];
  if (category === 'nature') return ['parkSocket', 'streetscape', 'districtEdge'];
  if (category === 'weapon') return filename.startsWith('blaster-') ? ['inventory', 'pickup', 'missionSupply'] : ['pickup', 'missionSupply', 'combatProp'];
  return ['propSocket', 'interaction', 'missionSetDress'];
}

const packDirectories = (await readdir(root, { withFileTypes: true }))
  .filter((entry) => entry.isDirectory() && entry.name.startsWith('kenney_'))
  .map((entry) => path.join(root, entry.name));

const files = (await Promise.all(packDirectories.map(walk))).flat().sort();
const catalog = files.map((absolutePath, index) => {
  const relativePath = path.relative(root, absolutePath).split(path.sep).join('/');
  const filename = path.basename(relativePath, '.glb');
  const pack = relativePath.split('/')[0];
  const category = classify(relativePath);
  return {
    id: `${pack.replace(/^kenney_/, '').replaceAll(/[^a-z0-9]+/gi, '-')}-${filename}-${index}`.toLowerCase(),
    path: `/${relativePath}`,
    sourcePack: pack,
    category,
    cityTags: cityTags(relativePath, category),
    scalePolicy: category === 'character' ? 'height-1.8' : category === 'vehicle' ? 'class-length' : 'socket-fit',
    visualAxis: category === 'vehicle' ? '-z' : 'source',
    collider: category === 'building' ? 'box' : category === 'vehicle' ? 'vehicleBox' : 'noneOrProxy',
    lodTier: category === 'building' ? 1 : category === 'prop' ? 2 : 0,
    spawnRoles: spawnRoles(category, filename)
  };
});

await mkdir(path.join(root, 'src/game/generated'), { recursive: true });
await writeFile(
  path.join(root, 'src/game/generated/AssetCatalog.generated.json'),
  `${JSON.stringify({ generatedAt: new Date().toISOString(), assetCount: catalog.length, assets: catalog }, null, 2)}\n`
);

const current = JSON.parse(await readFile(path.join(root, 'src/game/generated/AssetCatalog.generated.json'), 'utf8'));
console.log(`Cataloged ${current.assetCount} GLB assets across ${packDirectories.length} Kenney packs.`);
