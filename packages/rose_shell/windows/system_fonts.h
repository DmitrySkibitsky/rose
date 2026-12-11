#ifndef ROSE_SHELL_SYSTEM_FONTS_H_
#define ROSE_SHELL_SYSTEM_FONTS_H_

#include "messages.g.h"

namespace rose_shell {

// The interface font Windows is set to and the installed families.
class SystemFonts : public FontsApi {
 public:
  ErrorOr<DesktopFonts> Defaults() override;
  ErrorOr<flutter::EncodableList> Families() override;
};

}  // namespace rose_shell

#endif  // ROSE_SHELL_SYSTEM_FONTS_H_
