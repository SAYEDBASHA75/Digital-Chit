const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');

const projectRoot = __dirname;

const config = getDefaultConfig(projectRoot);

// ── Force Metro to ONLY look inside THIS project's node_modules ──────────────
// This prevents it from crawling up into the parent "Digital Chit Fund App (6)"
// folder and picking up conflicting web-app packages (e.g. wrong react-native).
config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
];

// Only watch THIS project folder, not the parent
config.watchFolders = [projectRoot];

// Block the parent node_modules from being resolved
config.resolver.blockList = [
  /.*Digital Chit Fund App \(6\)[/\\]node_modules.*/,
];

module.exports = config;
