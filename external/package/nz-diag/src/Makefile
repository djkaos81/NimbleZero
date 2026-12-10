# nz-diag: screens of the kit (EXTRA_INC: the SDK's nzui/)
CFLAGS ?= -O2
CFLAGS += -Wall -Wextra -Wno-format-truncation -std=gnu11

all: nz-diag nz-growpart nz-slot

nz-diag: nz-diag.c
	$(CC) $(CFLAGS) -Ishim $(EXTRA_INC) -o $@ nz-diag.c $(LDFLAGS)

nz-growpart: nz-growpart.c
	$(CC) $(CFLAGS) -o $@ nz-growpart.c $(LDFLAGS)

clean:
	rm -f nz-diag nz-growpart nz-slot

nz-slot: nz-slot.c
	$(CC) $(CFLAGS) -o $@ nz-slot.c $(LDFLAGS)
