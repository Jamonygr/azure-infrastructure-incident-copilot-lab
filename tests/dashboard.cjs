// Usage: node tests/dashboard.cjs [--capture] after ./Lab.ps1 -Demo
const { chromium } = require("playwright");
const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

(async () => {
  const root = path.resolve(__dirname, "..");
  const browser = await chromium.launch({headless:true});
  const capture = process.argv.includes("--capture");
  const issues = [];
  try {
    const page = await browser.newPage({offline: true, viewport:{ width:1320, height:1130 }});
    page.on("pageerror", e => issues.push(e.message));
    page.on("request", r => { if (!r.url().startsWith("file:")) issues.push(r.url()); });
    if (process.argv[2] === "--exercise") {
      for (const [i, stage] of ["Baseline","Incident","Recovery"].entries()) {
        await page.goto(pathToFileURL(path.resolve(process.argv[3], stage + ".html")).href);
        assert.deepEqual(issues, []);
        assert.equal(await page.locator("#mode").innerText(), "Offline Terraform");
        assert.equal(await page.locator("#state").innerText(), ["Baseline","Investigating","Checks passed"][i]);
        await page.locator("#review").click({timeout:3000});
        assert.equal(await page.locator("#checks .check small").count(), i + 1);
        if (stage === "Incident") assert.match(await page.locator("#steps").textContent(), /healthy\.tfvars/);
        if (stage === "Recovery") assert.doesNotMatch(await page.locator("#checks").innerText(), /Not captured/);
        console.log("PASS  Browser snapshot for " + stage);
      }
      assert.deepEqual(issues, []);
      return;
    }
    await page.goto(pathToFileURL(path.join(root, ".lab", "demo", "index.html")).href);
    assert.deepEqual(issues, []);
    assert.equal(await page.locator("#timeline button").count(), 5);
    assert.equal(await page.locator("#citations button").count(), 4);
    if (capture) await page.screenshot({path: path.join(root, "docs/images/dashboard.png"), fullPage:true});
    for (const width of [1320, 960, 768, 390, 320]) {
      await page.setViewportSize({width,height:900});
      const fits = async () => assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, "overflow at " + width);
      await page.locator("nav [data-view=overview]").click();
      await fits();
      await page.locator("#dnsTarget").focus();
      await page.keyboard.press("Enter");
      assert.equal(JSON.parse(await page.locator("#raw").innerText()).id, "ACT-07");
      await page.keyboard.press("Escape");
      for (const chip of await page.locator("#citations button").all()) {
        const id = await chip.innerText();
        await chip.focus();
        await page.keyboard.press("Enter");
        const record = JSON.parse(await page.locator("#raw").innerText());
        assert.equal(record.id, id);
        await fits();
        if (capture && id === "ARG-12" && width === 1320)
          await page.screenshot({path:path.join(root, "docs/images/record.png")});
        await page.keyboard.press("Escape");
        assert.equal(await page.locator("dialog").isVisible(), false);
      }
      await page.locator("nav [data-view=evidence]").click();
      await page.locator("#filters button").filter({hasText:"Activity Log"}).click();
      assert.equal(await page.locator("#records button").count(), 2);
      await fits();
      await page.locator("nav [data-view=verify]").click();
      assert.match(await page.locator("#diff").innerText(), /1 to add/);
      assert.match(await page.locator("#checks").innerText(), /Not captured/);
      await fits();
      await page.locator("nav [data-view=overview]").click();
      await page.locator("#review").click();
      assert.equal(await page.locator("#verify").isVisible(), true);
    }
    assert.deepEqual(issues, []);
    console.log("Dashboard passes at 5 widths. Keyboard, citations, filters, navigation and no remote requests verified.");
  } finally { await browser.close(); }
})().catch(err => { console.error(err); process.exitCode = 1; });
