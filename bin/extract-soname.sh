#!/usr/bin/env python3

"""
Extract SONAME of a shared library.
"""

import sys
import os

def usage():
    print(f'usage: {sys.argv[0]} <library path>', file=sys.stderr)
    sys.exit(1)

if len(sys.argv) < 2:
    usage()

filename = sys.argv[1]

if not os.path.exists(filename):
    print(f'Error: File not found: {filename}', file=sys.stderr)
    sys.exit(1)

if not os.path.isfile(filename):
    print(f'Error: Not a regular file: {filename}', file=sys.stderr)
    sys.exit(1)

try:
    import elftools
except ImportError:
    import re
    import subprocess

    def get_soname(filename):
        try:
            out = subprocess.check_output(['objdump', '-p', filename], 
                                         stderr=subprocess.DEVNULL)
            result = re.search(r'^\s+SONAME\s+(.+)$', out.decode('utf-8', errors='ignore'), 
                             re.MULTILINE)
            if result:
                return result.group(1)
            return ''
        except (subprocess.CalledProcessError, FileNotFoundError):
            return ''
    
else:
    import elftools.elf.elffile as elffile
    import elftools.construct.macros as macros
    import elftools.elf.structs as structs

    def get_soname(filename):
        try:
            with open(filename, 'rb') as stream:
                f = elffile.ELFFile(stream)
                dynamic = f.get_section_by_name('.dynamic')
                dynstr = f.get_section_by_name('.dynstr')
                
                if dynamic is None or dynstr is None:
                    return ''

                # Handle libraries built for different machine architectures:
                if f.header['e_machine'] == 'EM_X86_64':
                    st = structs.Struct('Elf64_Dyn',
                                        macros.ULInt64('d_tag'),
                                        macros.ULInt64('d_val'))
                elif f.header['e_machine'] == 'EM_386':
                    st = structs.Struct('Elf32_Dyn',
                                        macros.ULInt32('d_tag'),
                                        macros.ULInt32('d_val'))
                else:
                    return ''

                entsize = dynamic['sh_entsize']
                for k in range(dynamic['sh_size'] // entsize):
                    result = st.parse(dynamic.data()[k*entsize:(k+1)*entsize])

                    # The following value for the SONAME tag is specified in elf.h:
                    if result.d_tag == 14:
                        return dynstr.get_string(result.d_val)
        except Exception:
            return ''
        return ''
            
soname = get_soname(filename)
if soname:
    print(f'SONAME: {soname}')
    sys.exit(0)
else:
    print('no SONAME found', file=sys.stderr)
    sys.exit(1)
