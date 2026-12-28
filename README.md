# NACC (NA Cleantime Calculator)

![NACC app icon](icon.png)

NACC is a free app for members of Narcotics Anonymous. Enter your cleandate to see your cleantime and the keytags and medallions you’ve earned. NACC is written by NA members and operates independently of Narcotics Anonymous and Narcotics Anonymous World Services.

## Get the app

NACC is available for iPhone, iPad, compatible Macs, and Apple Watch. It requires iOS or iPadOS 17 or later on iPhone and iPad, and watchOS 10 or later on Apple Watch. [App Store listing and compatibility](https://apps.apple.com/us/app/nacc/id452299196)

[![Download on the App Store](img/Download_on_the_App_Store_Badge_US-UK_RGB_blk_092917.svg)](https://apps.apple.com/us/app/nacc/id452299196)

- [User guide](https://littlegreenviper.com/portfolio/nacc/)
- [Technical documentation](https://littlegreenviper.github.io/NACC/)
- [Changelog](CHANGELOG.md)

## Using NACC

Screenshots show NACC 8.0.1 on an iPhone 18 Pro Max simulator with an example cleandate.

### Set your cleandate

On the main NACC screen, tap **Select Your Cleandate** or the cleantime report to open the date picker. The report updates as you change the date. Tap **Done** to close the picker. NACC remembers your cleandate.

The main screen shows the report and your latest earned award. Touch and hold the report to **Copy Report**.

| First launch · Light | First launch · Dark |
| :---: | :---: |
| ![NACC main screen with no cleandate set in light mode](img/Image01.png) | ![NACC main screen with no cleandate set in dark mode](img/Image02.png) |

| Cleantime report · Light | Cleantime report · Dark |
| :---: | :---: |
| ![Cleantime report and latest earned medallion in light mode](img/Image06.png) | ![Cleantime report and latest earned medallion in dark mode](img/Image07.png) |

The picker accepts dates from October 5, 1953 through today. **Today** selects the current date. **Reset** restores the date you started with when you opened the picker.

On Mac Catalyst, use the **Month** and **Year** menus above the calendar to jump directly to a date. You can also open **Year**, type a year such as `1980`, and press Return. Then select the month and day.

On iPhone and iPad, the picker can use wheels when space is limited. The iPad app running on Mac always uses wheels.

| Calendar date picker · Light | Calendar date picker · Dark |
| :---: | :---: |
| ![Calendar date picker with the sample cleandate selected in light mode](img/Image03.png) | ![Calendar date picker with the sample cleandate selected in dark mode](img/Image04.png) |

| Wheel date picker · Light | Wheel date picker · Dark |
| :---: | :---: |
| ![Wheel date picker in landscape orientation in light mode](img/Image05.png) | ![Wheel date picker in landscape orientation in dark mode](img/Image05-dark.png) |

### Share or print the report

Tap the action button in the upper left of the main screen. Choose **Share My Cleantime** to open the system share sheet with the report text, a link to the cleandate, and an image of the current award when available.

NACC adds `&temp` to every link you share so the recipient can view your report without replacing their saved cleandate. In a browser, the link displays the keytag strip. [Example shared report](https://nacc.littlegreenviper.com/?2020-03-17&temp)

| Share or print options · Light | Share or print options · Dark |
| :---: | :---: |
| ![Sheet with Share My Cleantime, Print My Cleantime, and Cancel buttons in light mode](img/Image08.png) | ![Sheet with Share My Cleantime, Print My Cleantime, and Cancel buttons in dark mode](img/Image09.png) |

| Share sheet · Light | Share sheet · Dark |
| :---: | :---: |
| ![System share sheet for the cleantime report in light mode](img/Image10.png) | ![System share sheet for the cleantime report in dark mode](img/Image11.png) |

Choose **Print My Cleantime** to preview and print a formatted report with the current award.

| Print options · Light | Print options · Dark |
| :---: | :---: |
| ![Print options with a preview of the cleantime report in light mode](img/Image12.png) | ![Print options with a preview of the cleantime report in dark mode](img/Image13.png) |

### Add an anniversary to Calendar

Tap the calendar button beside the action button and allow calendar access if prompted. NACC prepares an all-day event starting on your cleandate, repeating annually, with a 9 a.m. alert. Review and save the event in the Calendar editor.

| Calendar event · Light | Calendar event · Dark |
| :---: | :---: |
| ![Calendar editor with a yearly NA anniversary event in light mode](img/Image15.png) | ![Calendar editor with a yearly NA anniversary event in dark mode](img/Image16.png) |

### View earned keytags and medallions

Once you reach 30 days, tap the NACC logo above the report to open **Keytag Array**. Tap the award below the report to open **Keytag Strip** before the first anniversary or **Medallions** once you reach one year. Use the tabs on the **Cleantime Recognition** screen to switch views.

Each tab opens with the last keytag or medallion in view. Spread two fingers to enlarge the image up to 200% of its opening size. Drag to see another part of the image, or pinch in until the whole image fits on screen.

Double-tap anywhere in the viewing area, including the empty space around the image, to restore the opening size and return to the last award. This also works after scrolling without zooming. With VoiceOver, choose **Reset Zoom** from the image’s actions. Sharing and printing always use the full image.

| Keytag Array · Light | Keytag Array · Dark |
| :---: | :---: |
| ![Earned keytags arranged in rows in light mode](img/Image19.png) | ![Earned keytags arranged in rows in dark mode](img/Image20.png) |

| Keytag Strip · Light | Keytag Strip · Dark |
| :---: | :---: |
| ![Earned keytags displayed as a vertical chain in light mode](img/Image21.png) | ![Earned keytags displayed as a vertical chain in dark mode](img/Image22.png) |

| Medallions · Light | Medallions · Dark |
| :---: | :---: |
| ![Earned medallions arranged in rows in light mode](img/Image23.png) | ![Earned medallions arranged in rows in dark mode](img/Image24.png) |

The action button on the recognition screen opens the system share sheet with the displayed image and a temporary link to that tab. Its available actions include saving the image to Photos and printing.

### About NACC

Tap the info button in the upper right of the main screen to open **About NACC**. Tap the logo there for the user guide. The links along the bottom open **App Settings**, the **Privacy** policy, and the Little Green Viper **Website**.

| About NACC · Light | About NACC · Dark |
| :---: | :---: |
| ![About NACC with version information and help links in light mode](img/Image17.png) | ![About NACC with version information and help links in dark mode](img/Image18.png) |

## Widgets and Apple Watch

NACC offers small and medium widgets on iPhone and iPad. Edit a widget to show only the report or to keep showing keytags after you start earning medallions.

The Apple Watch app shows the report, the latest award, and a scrollable keytag chain. You can change your cleandate on either the iPhone or the paired Watch. Watch face complications show your cleantime or award, depending on the available space.

## URL scheme and Universal Links

NACC accepts the following URL formats.

```text
nacc://[?YYYY-MM-DD[/N][&temp]]
https://nacc.littlegreenviper.com/[?YYYY-MM-DD[/N][&temp]]
```

Use an ISO 8601 calendar date such as `2020-03-17`. A dated link opens the main screen and saves the date by default. An optional tab index opens **Cleantime Recognition**.

| Index | Tab |
| --- | --- |
| `0` | Keytag Array |
| `1` | Keytag Strip |
| `2` | Medallions |

For cleantime under 30 days, a tab link opens the main screen. With at least 30 days and less than one year, a Medallions link opens Keytag Array.

- `nacc://` opens the installed app.
- `nacc://?1980-09-01` opens the main screen with September 1, 1980 as the cleandate.
- `nacc://?2020-03-17/0` opens Keytag Array for March 17, 2020.
- A Universal Link can open NACC on a device with the app installed. In a browser, the page shows the keytag strip and links to the App Store. [Example Keytag Strip link](https://nacc.littlegreenviper.com/?2020-03-17/1)

### Temporary cleandates

Append `&temp` after a valid date and optional tab index to view another cleandate for the current foreground session while preserving your saved date.

- `nacc://?1980-09-01&temp` opens a temporary report on the main screen.
- `nacc://?2020-03-17/1&temp` opens a temporary report on the Keytag Strip tab.
- A temporary Universal Link can also open a specific tab when NACC handles it. [Example temporary Medallions link](https://nacc.littlegreenviper.com/?2020-03-17/2&temp)

The temporary date applies to navigation, date-picker edits, sharing, printing, and saving images during the session. Opening a share or print sheet keeps the session active. Widgets and Apple Watch continue to use your saved cleandate.

Backgrounding or quitting NACC ends the temporary session. The app restores your saved date when you return. Opening a dated link without `&temp` ends the temporary session and saves the incoming date.

## Build from source

Open [NACC.xcworkspace](NACC.xcworkspace) in Xcode, select **Main App Target**, and run it on an iPhone or iPad simulator. Xcode resolves the Swift package dependencies.

| Swift package | Minimum version |
| --- | --- |
| [LGV_Cleantime](https://github.com/LittleGreenViper/LGV_Cleantime) | 1.5.0 |
| [LGV_UICleantime](https://github.com/LittleGreenViper/LGV_UICleantime) | 2.6.0 |
| [RVS_GeneralObserver](https://github.com/RiftValleySoftware/RVS_GeneralObserver) | 1.1.6 |
| [RVS_Generic_Swift_Toolbox](https://github.com/RiftValleySoftware/RVS_Generic_Swift_Toolbox) | 1.18.1 |
| [RVS_PersistentPrefs](https://github.com/RiftValleySoftware/RVS_PersistentPrefs) | 1.17.0 |
| [RVS_UIKit_Toolbox](https://github.com/RiftValleySoftware/RVS_UIKit_Toolbox) | 1.7.6 |

`LGV_UICleantime` supplies the keytag and medallion artwork, English report strings, and privacy manifest through its package resource bundle. NACC supplies its own icons, theme, interface and non-English report strings, and compact Watch complication day counts.

### Localization and accessibility

The project includes English, German, Greek, Spanish, Latin American Spanish, French, Italian, and Brazilian Portuguese resources for the app, Watch app, widgets, complications, Settings, permissions, and Siri intent.

Controls have localized accessibility labels and hints. Reports expose their text as accessibility values, including on image-only widgets and recognition pages. The report and help logo use native buttons for assistive technology and keyboard activation. Calendar editing, sharing, and printing use the system controls.

Run the resource and cleandate checks from the repository root. See the [test guide](Tests/README.md) for validating compiled bundles.

```sh
python3 Tests/validate-localizations.py
Tests/run-cleandate-tests.sh
```

### Appearance

`Sources/Shared/Resources/Palette.xcassets` supplies the Recovrr palette and branding. The iPhone and iPad app uses light, dark, and increased-contrast backgrounds, adaptive text colors, and the standard Apple system font. The launch screen uses a vector logo derived from `spec/Logo.pdf`. The Watch uses the dark palette, and the iPhone and iPad widget uses the system widget background. Full-color complications use the NACC logo, and tinted Watch faces use the monochrome template and the face’s chosen color.

## License and copyright

The code and keytag images are distributed under the [MIT License](LICENSE).

The medallion images render the standard bronze cleantime medallions. Narcotics Anonymous World Services, Inc. owns the copyright to the medallion designs. [NA World Services bronze medallions](https://cart-us.na.org/2-keytags-medallions-1/medallions-bronze)
