#
# This source file is part of the ENGAGE-HF iOS open-source project
#
# SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
#
# SPDX-License-Identifier: MIT
#

require "xcodeproj"

# Preserve the app's selected Swift package traits when fastlane updates the build number.
module Xcodeproj
  class Project
    module Object
      class XCRemoteSwiftPackageReference < AbstractObject
        attribute :traits, Array
      end
    end
  end
end
