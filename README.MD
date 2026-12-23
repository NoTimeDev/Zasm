# Zasm

Zasm is a library written in pure Zig for generating and executing x86_64 machine code on Windows and Unix-like systems.

NOTE: THIS IS NOT A FULL IMPLEMENTATION OF THE X86_64 INSTRUCTION SET.

## Development

Zasm is still under development, so its API and syntax may change at any point. Expect things to break!

## Documentation
#
You can find the docs [here](https://notimedev.github.io/Zasm).

You can also view an example of creating a JIT with Zasm [here](examples/JIT.md).

## Acknowledgements

While working on this project, I've learned a lot of things, and I figured it'd be nice to share some of the resources that helped me along the way.

If you're planning to make something similar, whether you want to contribute to Zasm, make a fork, or even build your own x86_64 code generator, hopefully these resources will be useflu to you too!

- [OSDev Wiki – x86-64 Instruction Encoding](https://wiki.osdev.org/X86-64_Instruction_Encoding)
- [Beginner's Guide to x86-64 Instruction Encoding](https://www.systutorials.com/beginners-guide-x86-64-instruction-encoding)
- [x86 and amd64 Instruction Reference](https://www.felixcloutier.com/x86/)
- [VEX and EVEX Encoding](https://zenn.dev/mod_poppo/articles/x86-64-vex-evex?locale=en)
- [XED-to-XML](https://github.com/andreas-abel/XED-to-XML)
- [AsmJitDb](https://github.com/asmjit/asmjit/blob/master/db/isa_x86.json)
