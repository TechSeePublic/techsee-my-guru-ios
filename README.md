# TechSee My Guru SDK for iOS

Add TechSee's self-service Wi-Fi coverage scan to your iOS app. The SDK scans a home with the camera, maps Wi-Fi signal strength onto the rooms, and returns a coverage report with a heat map.

- iOS 17 or later, on an iPhone with ARKit world tracking (the scan does not run in the simulator)
- Distributed as a Swift package of compiled frameworks
- Current version: see [Releases](../../releases)
- Needs credentials issued by TechSee: an API key, an API secret and a customer ID

## Install

1. In Xcode, choose **File → Add Package Dependencies…** and paste this repository's URL:

   ```
   https://github.com/TechSeePublic/techsee-my-guru-ios
   ```

2. Set **Dependency Rule** to **Up to Next Major Version** and enter `1.0.0`. Choose **Exact Version** if you want to control every upgrade yourself.
3. Add the **TechSeeGuru** product to your app target. Leave **TechSeeGuruShortcuts** on **None** unless the integration guide tells you otherwise.
4. Add `import TechSeeGuru` and build.

The frameworks in the package travel together. Do not link or embed them one by one.

## Integrate

The full integration guide, branding guide, Shortcut installation guide and troubleshooting live on the TechSee Knowledge Portal:

**My Connectivity Guru - iOS** — <https://knowledge.techsee.me/category/6b19356b4ee2e56c4ac66964>

A runnable sample app is in [`Examples/MyGuruSample`](Examples/MyGuruSample). Copy `DemoCredentials.swift.example` to `DemoCredentials.swift` and add your own test credentials before you run it.

## Versions

Versions follow [Semantic Versioning](https://semver.org): patch and minor versions do not break your code, and breaking changes come only in a new major version. Every change is listed in [CHANGELOG.md](CHANGELOG.md), and each version has a [release](../../releases) with its notes.

## Support

Contact your TechSee representative. To report a security problem, see [SECURITY.md](SECURITY.md).

## License

See [LICENSE](LICENSE). Third-party license texts are in [THIRD-PARTY-LICENSES](THIRD-PARTY-LICENSES).
