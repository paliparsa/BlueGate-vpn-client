#ifndef RUNNER_LICENSE_KEY_CRYPTO_H_
#define RUNNER_LICENSE_KEY_CRYPTO_H_

#include <windows.h>
#include <wincrypt.h>

#include <cstddef>
#include <optional>
#include <string>

namespace bluegate::license_key {

// CryptBinaryToStringA reports the encoded length without the
// terminating null on the second call. Keep every reported character:
// dropping one corrupts the DPAPI blob stored by the app.
inline std::optional<std::string> Base64Encode(const unsigned char* data,
                                               size_t size) {
  DWORD out_size = 0;
  if (!CryptBinaryToStringA(data, static_cast<DWORD>(size),
                            CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF,
                            nullptr, &out_size)) {
    return std::nullopt;
  }
  std::string out(out_size, '\0');
  if (!CryptBinaryToStringA(data, static_cast<DWORD>(size),
                            CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF,
                            out.data(), &out_size)) {
    return std::nullopt;
  }
  out.resize(out_size);
  return out;
}

inline bool Base64Decode(const std::string& text, std::string& out) {
  DWORD size = 0;
  if (!CryptStringToBinaryA(text.c_str(), 0, CRYPT_STRING_BASE64, nullptr,
                            &size, nullptr, nullptr)) {
    return false;
  }
  out.resize(size);
  if (!CryptStringToBinaryA(text.c_str(), 0, CRYPT_STRING_BASE64,
                            reinterpret_cast<BYTE*>(out.data()), &size,
                            nullptr, nullptr)) {
    return false;
  }
  out.resize(size);
  return true;
}

// License data-key wrapping with DPAPI (current user). Entropy binds
// the blob to this purpose.
inline std::optional<std::string> Dpapi(bool protect,
                                        const std::string& input_b64) {
  std::string input;
  if (!Base64Decode(input_b64, input)) return std::nullopt;
  static const char kEntropy[] = "BlueGate license key v1";
  DATA_BLOB in{static_cast<DWORD>(input.size()),
               reinterpret_cast<BYTE*>(input.data())};
  DATA_BLOB entropy{static_cast<DWORD>(sizeof(kEntropy) - 1),
                    reinterpret_cast<BYTE*>(const_cast<char*>(kEntropy))};
  DATA_BLOB out{};
  const BOOL ok = protect
                      ? CryptProtectData(&in, L"BlueGate VPN license key",
                                         &entropy, nullptr, nullptr, 0, &out)
                      : CryptUnprotectData(&in, nullptr, &entropy, nullptr,
                                           nullptr, 0, &out);
  if (!ok) return std::nullopt;
  auto result = Base64Encode(out.pbData, out.cbData);
  LocalFree(out.pbData);
  return result;
}

}  // namespace bluegate::license_key

#endif  // RUNNER_LICENSE_KEY_CRYPTO_H_
