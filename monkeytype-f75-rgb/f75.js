/* F75 wired RGB protocol and LED indices:
 * https://github.com/ibrokhimel/aula-f75-effects
 */
const F75 = (() => {
  const ledRows = [
    [0, 12, 18, 24, 30, 36, 42, 48, 54, 60, 66, 72, 78],
    [1, 7, 13, 19, 25, 31, 37, 43, 49, 55, 61, 67, 73, 79, 85],
    [2, 8, 14, 20, 26, 32, 38, 44, 50, 56, 62, 68, 74, 80, 86],
    [3, 9, 15, 21, 27, 33, 39, 45, 51, 57, 63, 69, 81, 87],
    [4, 10, 16, 22, 28, 34, 40, 46, 52, 58, 64, 70, 82, 88],
    [5, 11, 17, 35, 53, 59, 77, 83, 89],
  ];

  const layout = new Map([
    ...Array.from('`1234567890-=', (char, i) => [char, ledRows[1][i]]),
    ...Array.from('qwertyuiop[]\\', (char, i) => [char, ledRows[2][i + 1]]),
    ...Array.from("asdfghjkl;'", (char, i) => [char, ledRows[3][i + 1]]),
    ...Array.from('zxcvbnm,./', (char, i) => [char, ledRows[4][i + 1]]),
    [' ', 35], ['\t', 2], ['\n', 81],
    ['←', 77], ['↓', 83], ['↑', 82], ['→', 89],
  ]);

  const shifted = new Map(Array.from('~!@#$%^&*()_+{}|:"<>?',
    (char, i) => [char, '`1234567890-=[]\\;\',./'[i]]));

  function targetLeds(char) {
    if (!char) return [];
    const needsShift = shifted.has(char) || /^[A-Z]$/.test(char);
    const key = layout.get(shifted.get(char) ?? char.toLowerCase());
    if (key === undefined) return [];
    return needsShift ? [key, 4] : [key];
  }

  function frameFor(char) {
    const report = new Uint8Array(519);
    report.set([0x08, 0, 0, 1, 0, 122, 1]);
    for (const led of ledRows.flat()) report.set([26, 30, 38], 7 + 3 * led);
    for (const led of targetLeds(char)) report.set([255, 32, 32], 7 + 3 * led);
    return report;
  }

  function supportsRGB(collections) {
    return collections.some(collection =>
      collection.featureReports?.some(report => report.reportId === 6) ||
      supportsRGB(collection.children ?? []));
  }

  async function toggle(device, enabled) {
    const sequence = enabled
      ? [[0x39, 0x20, 0x06, 0, 1, 0], [0x3c, 0x20, 1, 0], [0x39, 0x20, 0x06, 1, 1, 0]]
      : [[0x3c, 0x20, 0, 0]];
    for (const [id, ...data] of sequence) {
      const report = new Uint8Array(519);
      report.set(data);
      try {
        await device.sendFeatureReport(id, report);
      } catch {
        // Some F75 revisions expose only the RGB report itself.
      }
    }
  }

  return { frameFor, supportsRGB, toggle };
})();
