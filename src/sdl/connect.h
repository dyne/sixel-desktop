/*
 * Copyright (C) 2026-2027 Dyne.org foundation
 * Designed, written and maintained by Denis Roio <jaromil@dyne.org>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#ifndef SIXEL_CONNECT_H
#define SIXEL_CONNECT_H

#include <stdbool.h>
#include "ssh/session.h"

enum { ST_CONNECT_PATH_CAPACITY = 4096 };

typedef struct {
    char host[1024], user[256], port[6];
    char identity[ST_CONNECT_PATH_CAPACITY], known_hosts[ST_CONNECT_PATH_CAPACITY];
    char window_manager[ST_XSIXEL_MANAGER_CAPACITY];
    char identity_path[ST_CONNECT_PATH_CAPACITY], known_hosts_path[ST_CONNECT_PATH_CAPACITY];
} st_connect_form;

bool st_connect_expand_path(const char *entry, char *path);
void st_connect_defaults(st_connect_form *form);
/* Returns 1 with validated fields, 0 when closed, or -1 on an SDL error. */
int st_connect_prompt(st_connect_form *form, const char *font, const char *message, bool error);

#endif
