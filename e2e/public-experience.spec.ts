import { expect, test } from '@playwright/test';

test('landing page has no horizontal overflow', async ({ page }) => {
  test.setTimeout(60_000);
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
  await expect(page.getByRole('alert')).toContainText('اسمك');
});

test('auth validation stays in Arabic and does not use native browser bubbles', async ({ page }) => {
  await page.goto('/auth?mode=signup', { waitUntil: 'domcontentloaded' });
  await page.waitForSelector('#auth-name', { state: 'visible', timeout: 15_000 });

  await page.getByLabel('الاسم').fill('مستخدم تجريبي');
  await page.getByLabel('البريد الإلكتروني').fill('not-an-email');
  await page.getByRole('textbox', { name: 'كلمة المرور' }).fill('123456');
  await page.getByRole('button', { name: 'إنشاء حساب' }).click();

  await expect(page.getByRole('alert')).toContainText('بريدًا إلكترونيًا');
});

test('public header mobile menu closes with Escape', async ({ page }, testInfo) => {
  test.skip(testInfo.project.name !== 'mobile', 'Mobile navigation only.');
  await page.goto('/', { waitUntil: 'domcontentloaded' });

  const menu = page.getByRole('button', { name: 'فتح القائمة' });
  await menu.click();
  await expect(page.getByRole('navigation', { name: 'القائمة على الجوال' })).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('navigation', { name: 'القائمة على الجوال' })).toBeHidden();
  await expect(menu).toBeFocused();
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
  test.setTimeout(60_000);
  await page.route('**/rest/v1/episodes**', (route) => route.abort());
  await page.goto('/podcasts', { waitUntil: 'domcontentloaded' });

  await expect(page.getByRole('textbox', { name: 'ابحث عن بودكاست أو مقدم' })).toBeVisible({ timeout: 15_000 });
  await expect(page.locator('body')).toContainText(/300 بودكاست|300.*بودكاست|بودكاستات?/, {
    timeout: 15_000,
  });
});

test('protected pages preserve their destination in the auth URL', async ({ page }) => {
  await page.goto('/missions', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/auth\?returnTo=%2Fmissions/);
});

test('medium landing layout has no horizontal overflow', async ({ page }) => {
  await page.setViewportSize({ width: 1024, height: 768 });
  await page.goto('/', { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(1200);
  const widths = await page.evaluate(() => ({
    viewport: document.documentElement.clientWidth,
    content: document.documentElement.scrollWidth,
  }));
  expect(widths.content).toBeLessThanOrEqual(widths.viewport);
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
