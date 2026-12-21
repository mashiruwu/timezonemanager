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
- Debug builds use Google's sample AdMob IDs. Production ads remain disabled until real IDs are added to `AdMobConfig.swift` and `Info.plist`.
