# Bok &nbsp; [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.13992088.svg)](https://doi.org/10.5281/zenodo.13992088) [![Documentation](https://img.shields.io/badge/Documentation-blue.svg)](https://broccolimicro.github.io/bok) [![Tests](https://github.com/broccolimicro/bok/actions/workflows/test.yml/badge.svg)](https://github.com/broccolimicro/bok/actions/workflows/test.yml) [![Release](https://github.com/broccolimicro/bok/actions/workflows/release.yml/badge.svg)](https://github.com/broccolimicro/bok/actions/workflows/release.yml)

**Write code, Build hardware.**

Bok is an open-source programming language and compiler that makes designing
chips feel like writing software. Instead of writing programs for a fixed
processor, Bok lets you compile your programs into digital circuits that can
run directly on an FPGA or form the basis of a custom chip.

Custom hardware can deliver exceptional performance and energy efficiency,
particularly for problems that conventional CPUs and GPUs cannot efficiently
solve. However, designing hardware requires specialized knowledge, and even
simple algorithms can require complex circuits. Bok aims to remove these
barriers.

Unlike traditional hardware description languages such as Verilog and VHDL, Bok
lets you express computations without manually managing clock cycles, state
machines, and control signals. Unlike conventional high-level synthesis tools,
Bok does not impose a sequential software execution model on hardware. Its
programming model is built around the natural properties of digital circuits:

- **Native parallelism:** Express sequential and concurrent computations directly.
- **Timing independence:** Describe what a computation does independently of when it completes.
- **Communicating processes:** Build complex systems from independent processes that exchange data.
- **Flexible abstraction:** Combine high-level algorithms with precise control over circuit implementation.
- **Compiler-driven optimization:** Give the compiler the information it needs to automate parallelization, pipelining, and control circuit generation.

For software engineers, Bok offers a familiar entry point into hardware design
without requiring years of digital design experience. For FPGA developers, Bok
provides a higher level of abstraction without giving up control over the
underlying hardware.

The goal is not to make hardware behave more like software. It is to make
hardware as easy to design, modify, and reuse as software while preserving the
advantages that make custom hardware valuable.

## Table of Contents
1. [Install](#install)
1. [Compile to Verilog for an FPGA](#compile-to-verilog-for-an-fpga)
1. [Wire-Level QDI Example](#wire-level-qdi-example)
1. [Build and Install From Source](#build)
1. [Run Tests](#run-tests)

<a name="install"></a>
## Install

This install script downloads the appropriate binaries for your system and places them in `/usr/local` (or `C:\Program Files (x86)\Bok` on windows)
```
curl -sL https://raw.githubusercontent.com/broccolimicro/bok/refs/heads/main/install.sh | sudo bash
```

<a name="function_example"></a>
## Compile to Verilog for an FPGA

Create a project and initialize its module.
```
$ mkdir mychip
$ cd mychip
$ bok mod init mychip
```

Put the following functions in `src/top.bok`. The adder reads two input
channels and sends their sum. The splitter uses a control channel to route
each input value to one of two output channels.
```
func add(chan A, B; chan S) {
	while {
		S.send(A.recv() + B.recv())
	}
}

func split(chan C; chan L; chan A, B) {
	while {
		if C.probe() == 0 {
			A.send(L.recv()) and C.recv()
		} or if C.probe() == 1 {
			B.send(L.recv()) and C.recv()
		}
	}
}
```

Generate Verilog RTL.
```
$ bok build
```

The build produces `build/src/add.v` and `build/src/split.v`. Use those
modules in your FPGA project and run synthesis, placement, routing, and
bitstream generation with your FPGA toolchain.

<a name="protocol_example"></a>
## Wire-Level QDI Example

Bok can also compile an explicit wire-level protocol to production rules,
a SPICE netlist, and layout for a QDI circuit. This example adds a
weak-conditioned half-buffer protocol to the project above.

Add the following import at the top of `src/top.bok`.
```
import "buffer"
```

Then we can create a new file `src/buffer.bok` with the following.
```
func buffer(chan L, R) {
	while {
		R.send(L.recv())
	}
}

proto wchb1b() : buffer {
	region 1 {
		L.f- and L.t-
		await L.e
		while {
			L.f+ xor L.t+
			await ~L.e
			L.f- and L.t-
			await L.e
		}
	} and {
		L.e+ and R.f- and R.t-
		await R.e & ~L.f & ~L.t
		while {
			await R.e & L.f {
				R.f+
			} or await R.e & L.t {
				R.t+
			}
			L.e-
			await ~R.e & ~L.f & ~L.t
			R.f- and R.t-
			L.e+
		}
	} and region 1 {
		R.e+
		await ~R.f & ~R.t
		while {
			await R.f | R.t
			R.e-
			await ~R.f & ~R.t
			R.e+
		}
	}
}
```

You can list out the modules with `bok mod show`.
```
$ bok mod show
buffer:buffer(chan,chan)
buffer:wchb1b()
top:add(chan,chan,chan)
top:split(chan,chan,chan,chan)
```

Build just the protocol to produce `build/src/wchb1b.prs`.
```
$ bok build "buffer:wchb1b()"
$ cat build/src/wchb1b.prs
require driven, stable, noninterfering
_Reset&L.t&R.e->v3- [keep]
~_Reset|~L.t&~R.e->v3+ [keep]
_Reset&L.f&R.e->v2- [keep]
~_Reset|~L.f&~R.e->v2+ [keep]
_Reset&v0&L.e'1->v1- {v0}
~_Reset|~v0|~L.e'1->v1+
_Reset&v1&L.e'1->v0- {v1}
~_Reset|~v1|~L.e'1->v0+
R.f'1|R.t'1->R.e'1-
~R.t'1&~R.f'1->R.e'1+
v3->R.t-
~v3->R.t+
v2->R.f-
~v2->R.f+
R.f|R.t->L.e-
~R.t&~R.f->L.e+
v1->L.t'1-
~v1->L.t'1+
v0->L.f'1-
~v0->L.f'1+
```

You can also pass the generated production rules back to Bok.
```
$ bok build build/src/wchb1b.prs
```

Or we can build the whole project again, synthesizing a layout for the `wchb1b`.
```
$ bok build
$ find build/
build/
build/src
build/src/project.gds
build/src/module.spi
build/src/add.v
build/src/split.v
build/src/buffer.v
build/src/wchb1b.prs
```

```
$ klayout build/src/project.gds
```

![wchb1b](https://github.com/user-attachments/assets/726b96d3-6ebe-49f3-8830-6ac17941b804)

## Nix Development Shell

Enable the `nix-command` and `flakes` experimental features in Nix.

Enter the development shell from this repository with:
```
nix develop
```

To use Bok from another flake, add it as an input and include its default
package in your development shell:
```nix
{
  inputs.bok.url = "git+https://github.com/broccolimicro/bok?ref=feature/cmake&submodules=1";

  outputs = { self, nixpkgs, bok, ... }: {
    devShells.x86_64-linux.default =
      let pkgs = import nixpkgs { system = "x86_64-linux"; };
      in pkgs.mkShell {
        packages = [ bok.packages.x86_64-linux.default ];
      };
  };
}
```

<a name="build"></a>
## Build and Install

### Linux

Install dependencies
```
sudo apt install ninja-build libqhull-dev libgraphviz-dev opencl-headers ocl-icd-opencl-dev mesa-opencl-icd python3-dev cmake
```

Clone the repository
```
git clone https://github.com/broccolimicro/bok.git
cd bok
git submodule update --init --recursive
```

Build
```
make linux
```

Install
```
./install-local.sh
```

### Windows

Install dependencies
```
pacman -Syu --noconfirm
pacman -S --needed --noconfirm base-devel
pacman -S --needed --noconfirm msys2-runtime-devel
pacman -S --needed --noconfirm mingw-w64-x86_64-toolchain
pacman -S --needed --noconfirm mingw-w64-x86_64-dlfcn
pacman -S --needed --noconfirm mingw-w64-x86_64-cmake
pacman -S --needed --noconfirm mingw-w64-x86_64-ninja
pacman -S --needed --noconfirm mingw-w64-x86_64-qhull
pacman -S --needed --noconfirm mingw-w64-x86_64-zlib
pacman -S --needed --noconfirm mingw-w64-x86_64-graphviz
pacman -S --needed --noconfirm mingw-w64-x86_64-opencl-headers
pacman -S --needed --noconfirm mingw-w64-x86_64-opencl-clhpp
pacman -S --needed --noconfirm mingw-w64-x86_64-opencl-icd
pacman -S --needed --noconfirm zip
pacman -S --needed --noconfirm curl
```

Clone the repository
```
git clone https://github.com/broccolimicro/bok.git
cd bok
git submodule update --init --recursive
```

Build
```
make windows
```

Install
```
./install-local.sh
export PATH="C:\\Program Files (x86)\\Bok\\bin:$PATH"
```

### Mac OS

Install dependencies
```
brew install cmake ninja qhull graphviz curl opencl-headers opencl-clhpp-headers ocl-icd
```

Clone the repository
```
git clone https://github.com/broccolimicro/bok.git
cd bok
git submodule update --init --recursive
```

Build
```
make macos
```

Install
```
./install-local.sh
```

### Vim Syntax Highlighting

```bash
mkdir -p ~/.vim/syntax
cp bok.vim ~/.vim/syntax
```

Add this to `~/.vimrc`
```
au BufRead,BufNewFile *.bok set filetype=bok
au BufRead,BufNewFile *.cog set filetype=bok
au! Syntax bok source ~/.vim/syntax/bok.vim
```

### Run Tests

To generate test binaries and then run the tests
```
make test
make check
```
