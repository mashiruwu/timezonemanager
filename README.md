# Timezone Manager

Timezone Manager is a SwiftUI iOS app for tracking cities and planning meeting times across time zones.

## Features

- Track local times for saved cities
- Search and add places with MapKit geocoding
- Pin important cities
- Preview future times across all saved locations
- Find meeting-time suggestions for selected participants based on configured working hours
- Share meeting-time suggestions with local times for everyone
- Organize and pin cities, with optional contact personalization
- Receive weekday availability notifications (Pro)
- Show local holiday context when planning (Pro)
- Configure time format, theme, work hours, and start of week

## Development notes

- The app supports iOS 17 and later.
- Debug builds use Google's sample AdMob IDs. Release builds keep ads off until the production IDs are set.

## Turning on ads for an App Store build

Set two build settings on the `timezonemanager` target, in the **Release** configuration (Build Settings → User-Defined):

- `GAD_APPLICATION_IDENTIFIER`: the AdMob app ID (`ca-app-pub-…~…`)
- `GAD_BANNER_AD_UNIT_ID`: the banner ad unit ID (`ca-app-pub-…/…`)

Both flow into `Info.plist` (`GADApplicationIdentifier`, `GADBannerAdUnitID`). `AdMobConfig` only turns ads on when both are set and neither is a Google test ID. The consent form (UMP) runs before any ad request, and `Info.plist` lists Google's 50 recommended SKAdNetwork IDs.
