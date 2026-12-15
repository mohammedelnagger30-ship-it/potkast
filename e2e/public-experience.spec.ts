import { expect, test } from '@playwright/test';

test('landing page has no horizontal overflow', async ({ page }) => {
  await page.goto('/', { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(1500);

  const widths = await page.evaluate(() => ({
    viewport: document.documentElement.clientWidth,
    content: document.documentElement.scrollWidth,
  }));
  expect(widths.content).toBeLessThanOrEqual(widths.viewport);
});

test('signup controls are labelled and announce errors', async ({ page }) => {
  await page.goto('/auth?mode=signup', { waitUntil: 'domcontentloaded' });
  await page.waitForSelector('#auth-name', { state: 'visible', timeout: 15_000 });

  await expect(page.getByLabel('الاسم')).toBeVisible();
  await expect(page.getByLabel('البريد الإلكتروني')).toBeVisible();
  await expect(page.getByRole('textbox', { name: 'كلمة المرور' })).toBeVisible();

  await page.getByLabel('البريد الإلكتروني').fill('user@example.com');
  await page.getByRole('textbox', { name: 'كلمة المرور' }).fill('123456');
  await page.getByRole('button', { name: 'إنشاء حساب' }).click();
  await expect(page.getByRole('alert')).toContainText('الاسم');
});

test('mobile navigation exposes menu and podcast search', async ({ page }, testInfo) => {
  test.skip(testInfo.project.name !== 'mobile', 'Mobile navigation only.');
  await page.goto('/', { waitUntil: 'domcontentloaded' });

  const menu = page.getByRole('button', { name: 'فتح القائمة' });
  await expect(menu).toBeVisible();
  await menu.click();

  await expect(page.getByRole('navigation', { name: 'القائمة على الجوال' })).toBeVisible();
  await expect(page.getByRole('link', { name: 'البحث في البودكاست' })).toBeVisible();
});

test('podcast cards do not nest interactive links', async ({ page }) => {
  await page.goto('/podcasts', { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(2500);

  const nestedLinks = await page.evaluate(() =>
    Array.from(document.querySelectorAll('a a')).length,
  );
  expect(nestedLinks).toBe(0);
});

test('podcast catalog remains available when episode queries fail', async ({ page }) => {
  await page.route('**/rest/v1/episodes**', (route) => route.abort());
  await page.goto('/podcasts', { waitUntil: 'domcontentloaded' });

  await expect(page.getByPlaceholder('ابحث عن بودكاست أو مقدم...')).toBeVisible();
  await expect(page.locator('body')).toContainText(/[1-9]\d* بودكاست في تطوير الذات/, {
    timeout: 15_000,
  });
});

test('200 percent text scaling does not create page overflow', async ({ page }) => {
  await page.goto('/', { waitUntil: 'domcontentloaded' });
  await page.evaluate(() => {
    document.documentElement.style.fontSize = '32px';
  });
  await page.waitForTimeout(800);

  const widths = await page.evaluate(() => ({
    viewport: document.documentElement.clientWidth,
    content: document.documentElement.scrollWidth,
  }));
  expect(widths.content).toBeLessThanOrEqual(widths.viewport);
});
