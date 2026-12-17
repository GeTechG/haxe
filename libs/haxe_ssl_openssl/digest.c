#include <stdbool.h>
#include <string.h>

#include <caml/misc.h>
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/fail.h>
#include <caml/alloc.h>

#include <openssl/crypto.h>
#include <openssl/err.h>
#include <openssl/evp.h>

CAMLnoret void ml_ssl_raise_error(void);
CAMLnoret void ml_ssl_raise_error_string(const char *);

#define Key_val(v) *((EVP_PKEY **)Data_custom_val(v))

static const EVP_MD *get_md(int alg) {
    switch (alg) {
        case 0: return EVP_md5();
        case 1: return EVP_sha1();
        case 2: return EVP_sha224();
        case 3: return EVP_sha256();
        case 4: return EVP_sha384();
        case 5: return EVP_sha512();
        case 6: return EVP_ripemd160();
        default:
            ml_ssl_raise_error_string("Unsupported hash algorithm");
    }
}

CAMLprim value ml_digest_make(value data, value alg) {
    CAMLparam2(data, alg);
    CAMLlocal1(hash);

    const EVP_MD *md = get_md(Int_val(alg));
    int md_size = EVP_MD_size(md);
    if (md_size <= 0) {
        ml_ssl_raise_error_string("Invalid hash algorithm size");
    }

    hash = caml_alloc_string((mlsize_t)md_size);

    ERR_clear_error();
    if (EVP_Digest(Bytes_val(data), caml_string_length(data), Bytes_val(hash), NULL, md, NULL) != 1) {
        ml_ssl_raise_error();
    }

    CAMLreturn(hash);
}

CAMLprim value ml_digest_sign(value data, value key, value alg) {
    CAMLparam3(data, key, alg);
    CAMLlocal1(signature);

    const EVP_MD *md = get_md(Int_val(alg));
    EVP_PKEY *pkey = Key_val(key);

    ERR_clear_error();
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    if (!ctx) {
        ml_ssl_raise_error_string("Failed to allocate EVP_MD_CTX");
    }

    if (EVP_DigestSignInit(ctx, NULL, md, NULL, pkey) != 1 ||
        EVP_DigestSignUpdate(ctx, Bytes_val(data), caml_string_length(data)) != 1) {
        EVP_MD_CTX_free(ctx);
        ml_ssl_raise_error();
    }

    size_t siglen = 0;
    if (EVP_DigestSignFinal(ctx, NULL, &siglen) != 1) {
        EVP_MD_CTX_free(ctx);
        ml_ssl_raise_error();
    }

    unsigned char *tmp_sig = OPENSSL_malloc(siglen > 0 ? siglen : 1);
    if (!tmp_sig) {
        EVP_MD_CTX_free(ctx);
        ml_ssl_raise_error_string("Out of memory allocating signature buffer");
    }

    if (EVP_DigestSignFinal(ctx, tmp_sig, &siglen) != 1) {
        OPENSSL_free(tmp_sig);
        EVP_MD_CTX_free(ctx);
        ml_ssl_raise_error();
    }

    EVP_MD_CTX_free(ctx);
    signature = caml_alloc_string(siglen);
    if (siglen > 0) {
        memcpy(Bytes_val(signature), tmp_sig, siglen);
    }
    OPENSSL_free(tmp_sig);

    CAMLreturn(signature);
}

CAMLprim value ml_digest_verify(value data, value signature, value key, value alg) {
    CAMLparam4(data, signature, key, alg);

    const EVP_MD *md = get_md(Int_val(alg));
    EVP_PKEY *pkey = Key_val(key);

    ERR_clear_error();
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    if (!ctx) {
        ml_ssl_raise_error_string("Failed to allocate EVP_MD_CTX");
    }

    if (EVP_DigestVerifyInit(ctx, NULL, md, NULL, pkey) != 1 ||
        EVP_DigestVerifyUpdate(ctx, Bytes_val(data), caml_string_length(data)) != 1) {
        EVP_MD_CTX_free(ctx);
        ml_ssl_raise_error();
    }

    int r = EVP_DigestVerifyFinal(ctx, Bytes_val(signature), caml_string_length(signature));
    EVP_MD_CTX_free(ctx);

    if (r < 0) {
        ml_ssl_raise_error();
    }

    CAMLreturn(Val_bool(r == 1));
}