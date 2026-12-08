#include <cstdio>
#include <string>

#include "license_key_crypto.h"

namespace {

bool Check(bool condition, const char* what, size_t size) {
  if (!condition) {
    std::fprintf(stderr, "license key crypto test failed: %s (size %zu)\n",
                 what, size);
  }
  return condition;
}

}  // namespace

int main() {
  using namespace bluegate::license_key;

  // Cover every Base64 padding case (31, 32 and 33 bytes) and the
  // actual 32-byte license data key through real DPAPI.
  for (size_t size = 1; size <= 64; ++size) {
    std::string plain(size, '\0');
    for (size_t i = 0; i < size; ++i) {
      plain[i] = static_cast<char>((i * 37 + size * 11) & 0xff);
    }

    auto encoded = Base64Encode(
        reinterpret_cast<const unsigned char*>(plain.data()), plain.size());
    if (!Check(encoded.has_value(), "base64 encode", size) ||
        !Check(encoded->size() % 4 == 0, "base64 padding", size)) {
      return 1;
    }
    std::string decoded;
    if (!Check(Base64Decode(*encoded, decoded), "base64 decode", size) ||
        !Check(decoded == plain, "base64 roundtrip", size)) {
      return 1;
    }

    auto wrapped = Dpapi(true, *encoded);
    if (!Check(wrapped.has_value(), "DPAPI wrap", size) ||
        !Check(wrapped->size() % 4 == 0, "wrapped padding", size)) {
      return 1;
    }
    auto unwrapped = Dpapi(false, *wrapped);
    if (!Check(unwrapped.has_value(), "DPAPI unwrap", size) ||
        !Check(*unwrapped == *encoded, "DPAPI roundtrip", size)) {
      return 1;
    }
  }
  return 0;
}
