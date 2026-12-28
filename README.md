# Todo 清单 · Linux

[官网](https://todo.evestudio.cn/) · [版本记录](CHANGELOG.md) · [备用下载](https://github.com/HzEveStudio/todo-list-linux/releases/tag/v4.2.0)

**4.2.0** 适用于 Intel 和 AMD 的 64 位电脑（x86_64 / amd64）。

## 快速安装

在 Debian、Ubuntu 或 Arch Linux 上打开终端，运行下面这条命令。

```bash
curl -fsSLO https://updatetodo.evestudio.cn/linux/todo-list-install.sh && bash todo-list-install.sh
```

安装脚本会识别系统、添加软件源并安装应用。按提示确认安装后，即可从应用菜单打开 **Todo清单**。

- Debian / Ubuntu 需要 APT 2.4 或以上版本。安装后随系统软件包更新。
- Arch Linux 使用 `pacman -Syu`，确认前请查看系统将要升级的软件包。

如果系统未安装 `curl`，可以[下载安装脚本](https://updatetodo.evestudio.cn/linux/todo-list-install.sh)，在下载目录运行 `bash todo-list-install.sh`。

## 直接下载

| 系统 | 安装包 | 更新方式 |
| --- | --- | --- |
| Debian / Ubuntu | [下载 .deb](https://updatetodo.evestudio.cn/linux/debian/todo-list_4.2.0-1_amd64.deb) | 手动下载新版，或通过快速安装添加软件源 |
| Arch Linux | [下载 .pkg.tar.zst](https://updatetodo.evestudio.cn/linux/arch/todo-list-4.2.0-1-x86_64.pkg.tar.zst) · [签名](https://updatetodo.evestudio.cn/linux/arch/todo-list-4.2.0-1-x86_64.pkg.tar.zst.sig) | 添加软件源后随 pacman 更新 |
| 其他 Linux 发行版 | [下载 AppImage](https://updatetodo.evestudio.cn/linux/appimage/4.2.0/todo-list-x86_64.AppImage) | 在应用内检查更新 |

### Debian / Ubuntu

用系统的软件安装程序打开下载的 `.deb` 文件，或在下载目录运行以下命令。

```bash
sudo apt install ./todo-list_4.2.0-1_amd64.deb
```

单独安装 `.deb` 不会添加软件源。

### AppImage

将文件保存到个人目录，在文件属性中勾选「允许作为程序执行」，然后双击打开。也可以在文件所在目录运行以下命令。

```bash
chmod +x todo-list-x86_64.AppImage
./todo-list-x86_64.AppImage
```

AppImage 需要 FUSE 2 支持。请将文件保存在当前用户有写入权限的目录，方便应用更新。

## 更新与卸载

| 操作 | Debian / Ubuntu | Arch Linux |
| --- | --- | --- |
| 通过软件源更新 | `sudo apt update && sudo apt install --only-upgrade todo-list` | `sudo pacman -Syu` |
| 卸载应用 | `sudo apt remove todo-list` | `sudo pacman -R todo-list` |

卸载后如需移除软件源，在安装脚本所在目录运行 `bash todo-list-install.sh remove`。使用 AppImage 的用户退出应用后删除该文件即可。卸载应用会保留个人数据。

## 下载校验

[SHA256 校验值](https://github.com/HzEveStudio/todo-list-linux/releases/download/v4.2.0/SHA256SUMS) · [校验文件签名](https://github.com/HzEveStudio/todo-list-linux/releases/download/v4.2.0/SHA256SUMS.asc) · [发布公钥](todo-list-linux.asc)

公钥指纹 `FE7F 4E1C 883B C203 9007 7120 CC02 3669 F2E2 FC9C`
