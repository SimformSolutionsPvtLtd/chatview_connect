![ChatView Connect - Simform LLC.](https://raw.githubusercontent.com/SimformSolutionsPvtLtd/chatview_connect/master/preview/banner.png)

# ChatView Connect

[![Build](https://github.com/SimformSolutionsPvtLtd/chatview_connect/actions/workflows/flutter.yaml/badge.svg?branch=master)](https://github.com/SimformSolutionsPvtLtd/chatview_connect/actions) [![chatview_connect](https://img.shields.io/pub/v/chatview_connect?label=chatview_connect)](https://pub.dev/packages/chatview_connect)

`chatview_connect` is a specialized wrapper for the [`chatview`][chatViewPackage]
package, providing seamless integration with Database & Storage for your Flutter chat app.

_Check out other amazing
open-source [Flutter libraries](https://simform-flutter-packages.web.app)
and [Mobile libraries](https://github.com/SimformSolutionsPvtLtd/Awesome-Mobile-Libraries) developed
by Simform Solutions!_

## Preview

| ChatList                                                                                                         | ChatView                                                                                                         |
|------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------|
| ![ChatList_Preview](https://raw.githubusercontent.com/SimformSolutionsPvtLtd/chatview/main/preview/chatlist.gif) | ![ChatView Preview](https://raw.githubusercontent.com/SimformSolutionsPvtLtd/chatview/main/preview/chatview.gif) |

## Features

- **Easy Setup:** Integrate with the [`chatview`][chatViewPackage] package in 3 steps:
    1. Initialize the package by specifying the **Cloud Service** (e.g., Firebase).
    2. Set the current **User ID**.
    3. Widget-wise controllers to use it with the [`chatview`][chatViewPackage] package:
       1. For `ChatList` obtain the **`ChatListManager`**
       2. For `ChatView` obtain the **`ChatManager`**
- Supports **one-on-one** and **group chats** with **media uploads** *(audio not supported).*

***Note:*** *Currently, it supports only Firebase Cloud Services. Support for additional cloud
services will be included in future releases.*

## Documentation

Visit our [documentation](https://simform-flutter-packages.web.app/chatViewConnect) site for
detailed implementation instructions, usage examples, advanced features, database &
storage structures, and rules.

## Installation

```yaml
dependencies:
  chatview_connect: <latest-version>
```

## AI agent skills

This package ships an [agent skill](https://dart.dev/tools/pub/package-skills) for coding agents
(Claude Code, Cursor, Copilot, Codex, …):

| Skill                       | Use it to                                                                                 |
|-----------------------------|-------------------------------------------------------------------------------------------|
| `chatview-connect-firebase` | Connect `ChatView` and `ChatList` to Firebase with `ChatManager` and `ChatListManager`    |

Install it from your app's root (needs Dart 3.10 or later):

```bash
dart run skills@ get
```

In scripts, or when a coding agent runs it, name the package and the agent:

```bash
dart run skills@ get --package chatview_connect --all --agent claude
```

Only packages that are direct dependencies of your app are scanned. Run the command again after
upgrading `chatview_connect` to update the skill. The `chatview` skills for the chat screen and the
chat list are installed the same way.

## Compatibility with [`chatview`][chatViewPackage]

| [`chatview`][chatViewPackage] version | `chatview_connect` version |
|---------------------------------------|----------------------------|
| `>=2.4.1 <3.0.0`                      | `0.0.1`                    |
| `>=3.0.0 <3.1.0`                      | `3.0.0`                    |
| `>=4.0.0 <5.0.0`                      | `4.0.0`                    |

`chatview_connect` 4.0.0 needs Flutter 3.47.0 and Dart 3.13.0 or newer. `chatview` 3.1.0 is not
supported; update to `chatview` 4.0.0.

## Support

For questions, issues, or feature
requests, [create an issue](https://github.com/SimformSolutionsPvtLtd/chatview_connect/issues)
on GitHub or reach out via the GitHub Discussions tab. We're happy to help and encourage community
contributions.

To contribute documentation updates specifically, please make changes to the `doc/documentation.md`
file and submit a pull request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

[chatViewPackage]: https://pub.dev/packages/chatview
