/*
 * Copyright (C) 2026-2027 Dyne.org foundation
 * Designed, written and maintained by Denis Roio <jaromil@dyne.org>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#pragma once

#include <SDL3/SDL.h>

enum { ST_LOGO_SIZE = 88 };
typedef struct st_logo st_logo;

st_logo *st_logo_create(SDL_Renderer *renderer);
bool st_logo_draw(st_logo *logo, const SDL_FRect *rect, Uint64 *deadline);
void st_logo_destroy(st_logo *logo);
