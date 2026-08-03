######################################################################################
# Makefile for making needed dll's
# use "make 32BIT=true" to compile for 32 bit system (default)
# use "make 32BIT=false" to compile for 64 bit system
# use "make SOLVER=foo" to compile only for selected LP-solvers
#	    where foo s a comma separated list
#	    Allowed solvers: CP=Cplex, XP=Xpress, SC=SCIP
#	    So e.g. "make SOLVER=SC,CP" would only compile for Cplex and SCIP
######################################################################################

# The historical native targets default to the original sibling layout, but
# callers can place components anywhere by overriding COMPONENT_SOURCE_ROOT
# or any individual *DIR variable.
COMPONENT_SOURCE_ROOT ?= ..
CSPDIR           ?= $(COMPONENT_SOURCE_ROOT)/CSP
CRPDIR           ?= $(COMPONENT_SOURCE_ROOT)/CRP
TAUHITASDIR      ?= $(COMPONENT_SOURCE_ROOT)/tauhitas
TAUROUNDERDIR    ?= $(COMPONENT_SOURCE_ROOT)/taurounder
LIBTAUARGUSDIR   ?= $(COMPONENT_SOURCE_ROOT)/libtauargus

32BIT            = true
#32BIT            = false

####### Compiler, tools and options
ifeq ($(32BIT), false)  # 64 bit assumed
    BITS         = -m64 -D_LP64
    ARCH         = x86_64
    CND_PLATFORM = MinGW-Windows64
    JAVADIR      = D:/Peter-Paul/Documents/Java/zulu8.52.0.23-ca-jdk8.0.282-win_x64
    GNUDIR       = C:/Progra~1/mingw-w64/x86_64-8.1.0-posix-seh-rt_v6-rev0/mingw64/bin
else                    # 32 bit assumed
    BITS         = -m32
    ARCH         = x86
    CND_PLATFORM = MinGW-Windows
    JAVADIR      = D:/Peter-Paul/Documents/Java/zulu8.52.0.23-ca-jdk8.0.282-win_i686
    GNUDIR       = C:/Progra~2/mingw-w64/i686-8.1.0-win32-sjlj-rt_v6-rev0/mingw32/bin
endif

SWIGDIR          = D:/Peter-Paul/Documents/Thuiswerk/Programmatuur/swigwin-4.0.1

CC               = $(GNUDIR)/gcc
CXX              = $(GNUDIR)/g++ -gstabs
WINDRES          = $(GNUDIR)/windres
MKDIR            = mkdir
RM               = rm -f
CP               = cp -p

# Solvers
SOLVER = CP,XP,SC# default is all three
comma:=,
null:=
space:= $(null) #
ifeq (,$(SOLVER)) # if not specified, use defaults
    USEDSOLVERS = CP XP SC
else
    USEDSOLVERS = $(subst $(comma), $(space), $(SOLVER))
endif

ifneq (,$(findstring CP,$(USEDSOLVERS)))
	CSPTARGETS += CPLEX
endif
ifneq (,$(findstring XP,$(USEDSOLVERS)))
	CSPTARGETS += XPRESS
endif
ifneq (,$(findstring SC,$(USEDSOLVERS)))
	CSPTARGETS += SCIP
endif

# This will override the settings in the subsystem Makefiles
# This way the GCC and JAVA and SWIG versions can easily be set the same 
# for all subsystems while the subsystem Makefiles can be used on their own as well
MYMAKEFLAGS      = 'JAVADIR=$(JAVADIR)' 'GNUDIR=$(GNUDIR)' 'BITS=$(BITS)'\
                   'ARCH=$(ARCH)' 'CND_PLATFORM=$(CND_PLATFORM)' 'SWIGDIR=$(SWIGDIR)'\
                   'CC=$(CC)' 'CXX=$(CXX)' 'WINDRES=$(WINDRES)' 'MKDIR=$(MKDIR)'\
                   'RM=$(RM)' 'CP=$(CP)' '32BIT=$(32BIT)'

#targets
.PHONY: CSP CRP modular rounder arguslib

all: modular rounder arguslib

CSP:
	$(MAKE) $(MYMAKEFLAGS) clean $(CSPTARGETS) -C $(CSPDIR)

CRP:
	$(MAKE) $(MYMAKEFLAGS) clean all SOLVER=$(SOLVER) -C $(CRPDIR)

modular: CSP
	$(MAKE) $(MYMAKEFLAGS) clean all SOLVER=$(SOLVER) -C $(TAUHITASDIR)

rounder: CRP
	$(MAKE) $(MYMAKEFLAGS) clean all -C $(TAUROUNDERDIR)

arguslib:
	$(MAKE) $(MYMAKEFLAGS) clean all -C $(LIBTAUARGUSDIR)

# Canonical Linux release entry points.  The historical Windows/NetBeans
# targets above remain unchanged; Linux uses the locked CMake graph.
TAUARGUS_RELEASE_IMAGE ?= tauargus-linux-release
TAUARGUS_RELEASE_VERSION := $(strip $(shell sed -n '1p' VERSION))
TAUARGUS_RELEASE_ARCHIVE ?= tauargus-$(TAUARGUS_RELEASE_VERSION)-linux-x86_64.tar.gz
TAUARGUS_SOURCE_COMMIT ?= $(shell test -z "$$(git status --porcelain --untracked-files=normal)" && git rev-parse HEAD || echo working-tree)

.PHONY: linux-configure linux-build linux-test linux-dist

linux-configure:
	cmake --preset linux-workspace

linux-build: linux-configure
	cmake --build --preset linux-workspace

linux-test:
	docker build --file containers/linux-toolchain.Dockerfile \
		--build-arg TAUARGUS_COMMIT=$(TAUARGUS_SOURCE_COMMIT) \
		--tag $(TAUARGUS_RELEASE_IMAGE) .

linux-dist: linux-test
	$(MKDIR) -p dist/linux
	container=$$(docker create $(TAUARGUS_RELEASE_IMAGE)); \
		trap 'docker rm "$$container" >/dev/null' EXIT; \
		docker cp "$$container:/src/$(TAUARGUS_RELEASE_ARCHIVE)" \
			dist/linux/$(TAUARGUS_RELEASE_ARCHIVE)
