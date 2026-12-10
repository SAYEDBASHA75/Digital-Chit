import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { execSync } from 'child_process';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

try {
  // 1. Run the generator script
  console.log('--- Generating and Verifying Unit Tests ---');
  execSync('node tests/unit/generateUnitTests.js', { stdio: 'inherit' });

  // 2. Execute Mocha unit tests
  console.log('\n--- Running Mocha Unit Test Suite ---');
  
  const resultsDir = path.resolve(__dirname);
  const resultsJsonPath = path.join(resultsDir, 'results.json');
  
  // Run mocha unit specs and outputs JSON results
  try {
    execSync('npx mocha "tests/unit/specs/*.cjs" --timeout 30000 --reporter json --reporter-options output=tests/unit/results.json', { stdio: 'inherit' });
  } catch (err) {
    // If some tests fail, execSync throws an error, but results.json will still be generated
    console.log('Mocha execution finished (with failures or errors)');
  }
  
  if (!fs.existsSync(resultsJsonPath)) {
    console.error('Error: results.json not found at', resultsJsonPath);
    process.exit(1);
  }

  // 3. Read results and format the final pass/fail summary
  const results = JSON.parse(fs.readFileSync(resultsJsonPath, 'utf-8'));
  const stats = results.stats;

  console.log('\n=========================================');
  console.log('          UNIT TEST SUITE SUMMARY        ');
  console.log('=========================================');
  console.log(`Total Suites Run : ${stats.suites}`);
  console.log(`Total Tests Run  : ${stats.tests}`);
  console.log(`Passing Tests    : ${stats.passes}`);
  console.log(`Failing Tests    : ${stats.failures}`);
  console.log(`Pending Tests    : ${stats.pending}`);
  console.log(`Duration         : ${(stats.duration / 1000).toFixed(2)} seconds`);
  console.log('=========================================');

  if (stats.failures > 0) {
    console.log('❌ Unit tests failed!');
    process.exit(1);
  } else {
    console.log('✅ All unit tests passed successfully!');
    process.exit(0);
  }

} catch (err) {
  console.error('Fatal error during unit test execution:', err.message);
  process.exit(1);
}
