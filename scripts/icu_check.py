"""Compile a regex with ICU's uregex_open (NSRegularExpression's engine).

Usage: python3 -I scripts/icu_check.py < pattern.txt
Prints the UErrorCode name; U_ZERO_ERROR means the pattern compiles.
"""
import ctypes
import ctypes.util
import sys

i18n = ctypes.CDLL(ctypes.util.find_library('icui18n'))
uc = ctypes.CDLL(ctypes.util.find_library('icuuc'))
open_name = next(n for n in ('uregex_open', 'uregex_open_76', 'uregex_open_75', 'uregex_open_74') if hasattr(i18n, n))
err_name = next(n for n in ('u_errorName', 'u_errorName_76', 'u_errorName_75', 'u_errorName_74') if hasattr(uc, n))
getattr(uc, err_name).restype = ctypes.c_char_p


def compile_pattern(pattern, flags=0):
    buf = pattern.encode('utf-16-le')
    units = (ctypes.c_uint16 * (len(buf) // 2)).from_buffer_copy(buf)
    uregex = ctypes.c_void_p()
    status = ctypes.c_int32(0)
    fn = getattr(i18n, open_name)
    fn.argtypes = [ctypes.c_void_p, ctypes.c_int32, ctypes.c_uint32,
                   ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_int32)]
    fn(ctypes.cast(units, ctypes.c_void_p), len(buf) // 2, flags, ctypes.byref(uregex), ctypes.byref(status))
    return uregex, status.value


def error_name(status):
    return getattr(uc, err_name)(status).decode()


if __name__ == '__main__':
    pattern = sys.stdin.read().rstrip('\n')
    regex, status = compile_pattern(pattern)
    print(f'U_ZERO_ERROR={status == 0} {error_name(status)}')
    if status != 0 or not regex.value:
        sys.exit(1)
    close_name = next(n for n in ('uregex_close', 'uregex_close_76', 'uregex_close_75', 'uregex_close_74') if hasattr(i18n, n))
    getattr(i18n, close_name)(regex)
