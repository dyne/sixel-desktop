# Copyright (C) 2026-2027 Dyne.org foundation
# Designed, written and maintained by Denis Roio <jaromil@dyne.org>
# SPDX-License-Identifier: GPL-3.0-or-later
include(FetchContent)
FetchContent_Declare(incbin
  URL https://codeload.github.com/graphitemaster/incbin/tar.gz/22061f51fe9f2f35f061f85c2b217b55dd75310d
  URL_HASH SHA256=5e98934364bbb09fa1c0cc46b612f22c87cc9d1df80dd8ea15078a69cf82cfff)
FetchContent_MakeAvailable(incbin)

if(MSVC)
  add_executable(sixel-incbin "${incbin_SOURCE_DIR}/incbin.c")
endif()

function(sixel_embed target source manifest asset_dir)
  target_include_directories(${target} PRIVATE "${incbin_SOURCE_DIR}")
  if(MSVC)
    set(data "${CMAKE_CURRENT_BINARY_DIR}/${target}-data.c")
    add_custom_command(OUTPUT "${data}"
      COMMAND sixel-incbin -o "${data}" "${manifest}"
      DEPENDS sixel-incbin "${manifest}" ${ARGN}
      WORKING_DIRECTORY "${asset_dir}" VERBATIM)
    target_sources(${target} PRIVATE "${data}")
  else()
    set_source_files_properties("${source}" PROPERTIES
      OBJECT_DEPENDS "${ARGN}"
      COMPILE_OPTIONS "-Wa,-I,${asset_dir}")
  endif()
endfunction()
