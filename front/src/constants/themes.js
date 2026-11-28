export const THEMES = [
  {
    id: 'noir',
    label: 'Тёмная',
    hint: 'золото и бархат',
  },
  {
    id: 'neon',
    label: 'Неон',
    hint: 'аркадный стол',
  },
  {
    id: 'grove',
    label: 'Роща',
    hint: 'ночной лес',
  },
]

export const DEFAULT_THEME = 'noir'
export const THEME_STORAGE_KEY = 'hat-theme'

/** Google Fonts query fragments — только семьи активной темы */
export const THEME_FONT_QUERIES = {
  noir: [
    'family=Cormorant+Garamond:ital,wght@0,600;0,700;1,600',
    'family=IBM+Plex+Sans:wght@400;500;600;700',
  ],
  neon: [
    'family=Syne:wght@600;700;800',
    'family=Space+Grotesk:wght@400;500;600;700',
  ],
  grove: [
    'family=Spectral:wght@600;700',
    'family=Figtree:wght@400;500;600;700',
  ],
}

export function themeFontsHref(themeId) {
  const parts = THEME_FONT_QUERIES[themeId] || THEME_FONT_QUERIES[DEFAULT_THEME]
  return `https://fonts.googleapis.com/css2?${parts.join('&')}&display=swap`
}
