#include <caml/misc.h>
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/custom.h>
#include <caml/fail.h>

#include <openssl/evp.h>
#include <openssl/pem.h>
#include <openssl/ui.h>
#include <openssl/err.h>

#include <limits.h>
#include <stdbool.h>
#include <string.h>

CAMLnoret void ml_ssl_raise_error_string(const char *);

#define Key_val(v) *((EVP_PKEY **)Data_custom_val(v))

static void ml_pkey_finalize(value v)
{
    EVP_PKEY *key = Key_val(v);
    if (key != NULL)
    {
        EVP_PKEY_free(key);
    }
}

static struct custom_operations pkey_ops = {
    .identifier = "ml_pkey",
    .finalize = ml_pkey_finalize,
    .compare = custom_compare_default,
    .hash = custom_hash_default,
    .serialize = custom_serialize_default,
    .deserialize = custom_deserialize_default,
};

static int no_prompt_password_cb(char *buf, int size, int rwflag, void *u)
{
    (void)rwflag;
    if (u == NULL || size <= 0)
    {
        return 0;
    }
    const char *pass = (const char *)u;
    size_t len = strlen(pass);
    if (len > (size_t)size)
    {
        len = (size_t)size;
    }
    memcpy(buf, pass, len);
    return (int)len;
}

CAMLprim value ml_key_load_file(value file, value is_public, value vpass)
{
    CAMLparam3(file, is_public, vpass);
    CAMLlocal1(vkey);

    if (!caml_string_is_c_safe(file))
    {
        ml_ssl_raise_error_string("invalid key file path (contains zero byte)");
    }

    bool is_public_ = Is_some(is_public) ? Bool_val(Field(is_public, 0)) : false;

    const char *pass = NULL;
    if (Is_some(vpass))
    {
        value pass_value = Field(vpass, 0);
        pass = String_val(pass_value);
    }

    ERR_clear_error();
    BIO *bio = BIO_new_file(String_val(file), "rb");
    if (!bio)
    {
        ERR_clear_error();
        ml_ssl_raise_error_string("failed to open key file");
    }

    EVP_PKEY *pkey = NULL;

    if (is_public_)
    {
        pkey = PEM_read_bio_PUBKEY(bio, NULL, no_prompt_password_cb, (void *)pass);
    }
    else
    {
        pkey = PEM_read_bio_PrivateKey(bio, NULL, no_prompt_password_cb, (void *)pass);
    }

    if (pkey) {
      BIO_free(bio);
      vkey = caml_alloc_custom(&pkey_ops, sizeof(EVP_PKEY *), 0, 1);
      Key_val(vkey) = pkey;
      CAMLreturn(vkey);
    }

    ERR_clear_error();
    int r = BIO_reset(bio);
    if (r < 0) {
        BIO_free(bio);
        ERR_clear_error();
        ml_ssl_raise_error_string("failed to reset BIO");
    }

    if (is_public_)
    {
        pkey = d2i_PUBKEY_bio(bio, NULL);
    }
    else
    {
        pkey = d2i_PrivateKey_bio(bio, NULL);
    }

    BIO_free(bio);

    if (pkey) {
        vkey = caml_alloc_custom(&pkey_ops, sizeof(EVP_PKEY *), 0, 1);
        Key_val(vkey) = pkey;
        CAMLreturn(vkey);
    }

    ERR_clear_error();
    ml_ssl_raise_error_string("failed to read key from file");
}

CAMLprim value ml_key_read_pem(value data, value is_public, value vpass) {
    CAMLparam3(data, is_public, vpass);
    CAMLlocal1(vkey);

    mlsize_t dlen = caml_string_length(data);
    if (dlen > (mlsize_t)INT_MAX) {
        ml_ssl_raise_error_string("PEM data too large");
    }

    ERR_clear_error();
    BIO *mem = BIO_new_mem_buf(Bytes_val(data), (int)dlen);
    if (!mem) {
        ERR_clear_error();
        ml_ssl_raise_error_string("failed to create BIO for PEM");
    }

    const char *pass = NULL;
    if (Is_some(vpass)) {
        pass = String_val(Field(vpass, 0));
    }
    EVP_PKEY *key;
    if (Bool_val(is_public)) {
        key = PEM_read_bio_PUBKEY(mem, NULL, no_prompt_password_cb, (void*)pass);
    } else {
        key = PEM_read_bio_PrivateKey(mem, NULL, no_prompt_password_cb, (void*)pass);
    }

    BIO_free(mem);

    if (!key) {
        ERR_clear_error();
        ml_ssl_raise_error_string("failed to read PEM");
    }

    vkey = caml_alloc_custom(&pkey_ops, sizeof(EVP_PKEY *), 0, 1);
    Key_val(vkey) = key;

    CAMLreturn(vkey);
}

CAMLprim value ml_key_read_der(value data, value is_public) {
    CAMLparam2(data, is_public);
    CAMLlocal1(vkey);

    ERR_clear_error();
    EVP_PKEY *key;
    const unsigned char *buf = (void*)Bytes_val(data);
    if (Bool_val(is_public)) {
        key = d2i_PUBKEY(NULL, &buf, caml_string_length(data));
    } else {
        key = d2i_AutoPrivateKey(NULL, &buf, caml_string_length(data));
    }

    if (!key) {
        ERR_clear_error();
        ml_ssl_raise_error_string("failed to read DER");
    }

    vkey = caml_alloc_custom(&pkey_ops, sizeof(EVP_PKEY *), 0, 1);
    Key_val(vkey) = key;

    CAMLreturn(vkey);
}