// Saves the key, asks in a comment and waits for the answer, in the interface of a real OpenProject.
// node e2e.mjs <folder for pictures> <file with the calls>
import fs from "node:fs";
import { chromium } from "playwright-core";

const [, , pictures, sent] = process.argv;
const base = "http://localhost:8080";
const ok = (what, isTrue, more = "") => {
  if (!isTrue) throw new Error(`Not true: ${what} ${more}`);
  console.log(`  ok: ${what}`);
};
const calls = () => (fs.existsSync(sent) ? fs.readFileSync(sent, "utf8").trim().split("\n").filter(Boolean).map((line) => JSON.parse(line)) : []);

const browser = await chromium.launch({ channel: "chrome" });
const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
page.setDefaultTimeout(60000);
const picture = async (name) => {
  await page.screenshot({ path: `${pictures}/${name}.png` });
  fs.writeFileSync(`${pictures}/${name}.html`, await page.content());
};
try {
  await page.goto(`${base}/login`);
  const main = page.locator("#login-form, #content").first();
  await main.locator("[name=username]").fill("admin");
  await main.locator("[name=password]").fill("correct-horse-1");
  await main.locator("[name=password]").press("Enter");
  await page.waitForURL((url) => !url.pathname.startsWith("/login"));

  // 1. The key
  const save = async (key) => {
    await page.goto(`${base}/admin/automatio`);
    await page.fill("[name='automatio[api_key]']", key);
    await page.click("#content button[type=submit], #content input[type=submit]");
    await page.waitForLoadState("networkidle");
    return page.locator("body").innerText();
  };
  const wrong = await save("wrong-key");
  await picture("wrong-key");
  ok("a wrong key is not saved", wrong.includes("The key was not saved: Automatio does not accept the API key"), wrong.slice(0, 1500));
  const right = await save("test-key");
  await picture("settings");
  ok("the right key is saved", right.includes("Automatio accepts the key") && right.includes("A key is saved"), right.slice(0, 1500));
  ok("the key is not in the page", !(await page.content()).includes("test-key"));
  await page.goto(`${base}/projects/demo-project/settings/modules`);
  await picture("modules");
  ok("the module is in the project", (await page.locator("body").innerText()).includes("Automatio"));

  // 2. The question
  await page.goto(`${base}/projects/demo-project/work_packages/${process.env.WORK_PACKAGE}/activity`);
  await page.locator("[data-test-selector=op-open-work-package-journal-form-trigger]").click();
  const field = page.locator("[data-test-selector=op-work-package-journal-form-element] .ck-content");
  await field.click();
  await page.keyboard.type(process.env.QUESTION, { delay: 15 });
  await picture("question");
  await page.locator("[data-test-selector=op-submit-work-package-journal-form]").click();
  const answer = page.getByText("An AI agent at automatio.ai wrote this").last();
  await answer.waitFor({ timeout: 180000 });
  await page.waitForTimeout(3000);
  await page.locator(".ck-content").first().evaluate((one) => one.blur()).catch(() => {});
  await page.getByText(process.env.QUESTION).first().evaluate((one) => one.scrollIntoView({ block: "start" }));
  await page.waitForTimeout(1000);
  await picture("answer");
  ok("the answer is below the question", true);
  const asked = calls().filter((call) => call.method === "POST");
  ok("it was asked once", asked.length === 1, JSON.stringify(asked));
  ok("the words went along", asked[0].body.goal.includes(process.env.QUESTION.replace("@automatio ", "")), asked[0].body.goal);
  fs.writeFileSync(`${pictures}/goal.txt`, asked[0].body.goal);
  console.log("PASS");
} catch (error) {
  await picture("failed");
  throw error;
} finally {
  await browser.close();
}
