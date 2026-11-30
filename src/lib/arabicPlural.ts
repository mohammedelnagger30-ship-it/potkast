import { formatCount } from './formatNumber';

interface PluralForms {
  zero?: string;
  one: string;
  two: string;
  few: string;
  many: string;
}

/**
 * Arabic plural rules for the counts shown in the UI. The number itself always
 * goes through formatCount so every screen keeps the same Latin numeral style.
 */
export function pluralArabic(count: number, forms: PluralForms): string {
  const absolute = Math.abs(Math.trunc(count));
  const lastTwo = absolute % 100;

  let form: string;
  if (absolute === 0) form = forms.zero ?? forms.many;
  else if (absolute === 1) form = forms.one;
  else if (absolute === 2) form = forms.two;
  else if (lastTwo >= 3 && lastTwo <= 10) form = forms.few;
  else form = forms.many;

  return `${formatCount(count)} ${form}`;
}
