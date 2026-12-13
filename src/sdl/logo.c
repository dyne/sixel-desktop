/*
 * Copyright (C) 2026-2027 Dyne.org foundation
 * Designed, written and maintained by Denis Roio <jaromil@dyne.org>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include "logo.h"
#include "incbin.h"

#define GIF_BIGE (SDL_BYTEORDER == SDL_BIG_ENDIAN)
#include "gif_load.h"

INCBIN(DyneLogo, "dyne_org_logo_88.gif");

enum { SOURCE_SIZE = 4 * ST_LOGO_SIZE };

typedef struct {
    Uint8 *alpha;
    Uint64 end_ms;
} logo_frame;

struct st_logo {
    SDL_Renderer *renderer;
    logo_frame *frames;
    SDL_Texture *texture;
    int texture_size, texture_frame;
    int count;
    Uint64 start_ms;
};

typedef struct {
    st_logo *logo;
    Uint8 *canvas;
    bool failed;
} logo_decoder;

static void read_frame(void *context, struct GIF_WHDR *gif)
{
    logo_decoder *decoder = context;
    st_logo *logo = decoder->logo;
    if (decoder->failed) return;
    /* Frame offsets are relative to the transparent logo canvas. */
    if (gif->xdim != SOURCE_SIZE || gif->ydim != SOURCE_SIZE ||
        gif->frxo + gif->frxd > SOURCE_SIZE || gif->fryo + gif->fryd > SOURCE_SIZE || gif->intr || !gif->cpal || gif->nfrm <= 0 ||
        gif->mode == GIF_PREV || gif->time <= 0) {
        SDL_SetError("Unsupported frame in the embedded Dyne.org logo");
        decoder->failed = true;
        return;
    }
    if (!logo->frames) {
        logo->frames = SDL_calloc((size_t)gif->nfrm, sizeof(*logo->frames));
        if (!logo->frames) {
            decoder->failed = true;
            return;
        }
    }
    for (int y = 0; y < gif->fryd; ++y) {
        Uint8 *row = decoder->canvas + (gif->fryo + y) * SOURCE_SIZE + gif->frxo;
        for (int x = 0; x < gif->frxd; ++x) {
            /* The supplied white logotype is a one-bit coverage mask. */
            if (gif->bptr[y * gif->frxd + x] != gif->tran) row[x] = 255;
        }
    }

    Uint64 previous_end = logo->count ? logo->frames[logo->count - 1].end_ms : 0;
    logo_frame *frame = &logo->frames[logo->count++];
    frame->end_ms = previous_end + (Uint64)gif->time * 10;
    frame->alpha = SDL_malloc(SOURCE_SIZE * SOURCE_SIZE);
    if (!frame->alpha) {
        decoder->failed = true;
        return;
    }
    SDL_memcpy(frame->alpha, decoder->canvas, SOURCE_SIZE * SOURCE_SIZE);
    if (gif->mode == GIF_BKGD) {
        for (int y = 0; y < gif->fryd; ++y)
            SDL_memset(decoder->canvas + (gif->fryo + y) * SOURCE_SIZE + gif->frxo, 0, gif->frxd);
    }
}

st_logo *st_logo_create(SDL_Renderer *renderer)
{
    st_logo *logo = SDL_calloc(1, sizeof(*logo));
    if (!logo) return NULL;
    logo->renderer = renderer;
    logo_decoder decoder = {.logo = logo, .canvas = SDL_calloc(SOURCE_SIZE * SOURCE_SIZE, 1)};
    if (!decoder.canvas) {
        st_logo_destroy(logo);
        return NULL;
    }
    long count = GIF_Load((void *)gDyneLogoData, gDyneLogoSize, read_frame, NULL, &decoder, 0);
    SDL_free(decoder.canvas);
    if (decoder.failed || count <= 0 || count != logo->count) {
        if (!decoder.failed) SDL_SetError("Could not decode the embedded Dyne.org logo");
        st_logo_destroy(logo);
        return NULL;
    }
    logo->start_ms = SDL_GetTicks();
    return logo;
}

/* Average source coverage before scaling. A 1x display uses all sixteen
 * samples per pixel, so thin curves keep their weight at the logical size. */
static bool update_texture(st_logo *logo, int frame, int size)
{
    if (size != logo->texture_size) {
        SDL_DestroyTexture(logo->texture);
        logo->texture = SDL_CreateTexture(logo->renderer, SDL_PIXELFORMAT_RGBA32,
                                          SDL_TEXTUREACCESS_STREAMING, size, size);
        if (!logo->texture || !SDL_SetTextureBlendMode(logo->texture, SDL_BLENDMODE_BLEND) ||
            !SDL_SetTextureScaleMode(logo->texture, SDL_SCALEMODE_LINEAR)) return false;
        logo->texture_size = size;
    } else if (frame == logo->texture_frame) {
        return true;
    }

    void *pixels;
    int pitch;
    if (!SDL_LockTexture(logo->texture, NULL, &pixels, &pitch)) return false;
    const int step = SOURCE_SIZE / size;
    const int samples = step * step;
    const Uint8 *mask = logo->frames[frame].alpha;
    for (int y = 0; y < size; ++y) {
        SDL_Color *row = (SDL_Color *)((Uint8 *)pixels + y * pitch);
        for (int x = 0; x < size; ++x) {
            unsigned sum = 0;
            const Uint8 *block = mask + y * step * SOURCE_SIZE + x * step;
            for (int dy = 0; dy < step; ++dy)
                for (int dx = 0; dx < step; ++dx)
                    sum += block[dy * SOURCE_SIZE + dx];
            row[x] = (SDL_Color){255, 255, 255, (Uint8)((sum + samples / 2) / samples)};
        }
    }
    SDL_UnlockTexture(logo->texture);
    logo->texture_frame = frame;
    return true;
}

bool st_logo_draw(st_logo *logo, const SDL_FRect *rect, Uint64 *deadline)
{
    Uint64 now = SDL_GetTicks();
    Uint64 elapsed = (now - logo->start_ms) % logo->frames[logo->count - 1].end_ms;
    int i = 0;
    while (elapsed >= logo->frames[i].end_ms) ++i;
    *deadline = now + (logo->frames[i].end_ms - elapsed);
    float sx, sy;
    if (!SDL_GetRenderScale(logo->renderer, &sx, &sy)) return false;
    float scale = SDL_max(sx, sy);
    int size = ST_LOGO_SIZE;
    while (size < SOURCE_SIZE && size < ST_LOGO_SIZE * scale) size *= 2;
    return update_texture(logo, i, size) && SDL_RenderTexture(logo->renderer, logo->texture, NULL, rect);
}

void st_logo_destroy(st_logo *logo)
{
    if (!logo) return;
    SDL_DestroyTexture(logo->texture);
    for (int i = 0; i < logo->count; ++i) SDL_free(logo->frames[i].alpha);
    SDL_free(logo->frames);
    SDL_free(logo);
}
