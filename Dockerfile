
# First, we need to download the Ubuntu docker image.
FROM ubuntu:18.04

# Here, we are doing some updates, to be safe! Better safe than sorry.
RUN apt update; apt -y upgrade; apt -y autoclean; apt -y autoremove 

# Let's get it started ...
# We need git to clone our OpenSSL wrapper, the LibcryptoSEC.
# Also, we need wget to dowload a specific version of OpenSSL.
# Finally, gcc, g++, and make to get it done :)
RUN apt -y install git wget gcc g++ make python3 vim

# Let's create a safe /home/ to go. It is not a proper user, it is just a folder.
RUN mkdir /home/sgc

# Let's install OpenSSL, as you know, OpenSSL is a open source project to use crypto.
# Here, we will download version 1.0.2k and install it in /usr/local/ssl/ in order to not mess with the OS's one. 
RUN cd /home/sgc/ \
    && wget https://www.openssl.org/source/old/1.0.2/openssl-1.0.2k.tar.gz \
    && echo '6b3977c61f2aedf0f96367dcfb5c6e578cf37e7b8d913b4ecb6643c3cb88d8c0  openssl-1.0.2k.tar.gz' | sha256sum -c - \
    && tar -xvf openssl-1.0.2k.tar.gz \
    && cd openssl-1.0.2k/ \
    && ./config shared -Wl,-rpath -Wl,/usr/local/ssl/lib -L/usr/local/ssl/lib -I/usr/local/ssl/include \
    && make \
    && make install

# Libp11
RUN cd /home/sgc/ \
    && wget https://github.com/OpenSC/libp11/releases/download/libp11-0.4.7/libp11-0.4.7.tar.gz \
    && echo '32e486d4279e09174b63eb263bc840016ebfa80b0b154390c0539b211aec0452  libp11-0.4.7.tar.gz' | sha256sum -c - \
    && tar -xvf libp11-0.4.7.tar.gz \
    && cd libp11-0.4.7/ \
    && export OPENSSL_CFLAGS=-I/usr/local/ssl/include \
    && export OPENSSL_LIBS="-Wl,-rpath -Wl,/usr/local/ssl/lib -L/usr/local/ssl/lib -lcrypto -ldl" \
    && ./configure --prefix=/opt/libp11 \
    && make \
    && make install

# And now, LibcryptoSEC.
RUN cd /home/sgc/ \
    && git clone https://github.com/LabSEC/libcryptosec.git \
    && cd libcryptosec/ \
    && git checkout d01abef8c80f746f08f345f7b7883c1d4462ef86 \
    && export OPENSSL_PREFIX=/usr/local/ssl \
    && export OPENSSL_LIBDIR=$OPENSSL_PREFIX/lib \
    && export LIBP11_PREFIX=/opt/libp11 \
    && export LIBP11_LIBDIR=$LIBP11_PREFIX/lib \
    && make \
    && make install
	
# Setup a nice welcoming message :)
#RUN echo '\ncat /opt/README' >> ~/.bashrc

# Application source and the input used by the smoke test.
WORKDIR /home/sgc/pam
COPY Makefile main.cpp web_main.cpp ./
COPY include ./include
COPY src ./src
COPY document ./document
COPY tests ./tests
COPY tools ./tools
COPY scripts ./scripts
COPY third_party ./third_party
COPY views ./views
COPY public ./public

# Start an interactive shell in the project directory. From here, run:
#   make test
CMD ["/bin/bash"]
