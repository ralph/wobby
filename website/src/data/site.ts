// The site's pages, and what changes on the day of the release.
export const routes = {
  home: '/',
  support: '/support/',
  privacy: '/datenschutz/',
  legal: '/impressum/',
} as const;

/** Set to true once the app is in the App Store: the badge replaces "Bald im App Store". */
export const released = false;
export const appStoreURL = 'https://apps.apple.com/app/id6852461701';
