'use strict';
const fs = require('fs');
const validator = require(process.env.VALIDATOR_PATH);
const [assetPath, outputPath] = process.argv.slice(2);
(async () => {
  const bytes = fs.readFileSync(assetPath);
  const report = await validator.validateBytes(new Uint8Array(bytes), {
    uri: require('path').basename(assetPath), format: 'glb', maxIssues: 0, writeTimestamp: false,
  });
  fs.writeFileSync(outputPath, JSON.stringify(report, null, 2));
  console.log(`Khronos glTF Validator ${validator.version()} errors=${report.issues.numErrors} warnings=${report.issues.numWarnings} infos=${report.issues.numInfos} hints=${report.issues.numHints}`);
})().catch((error) => { console.error(error.stack || String(error)); process.exitCode = 1; });
