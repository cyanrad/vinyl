.DEFAULT_GOAL := build
.PHONY: build build-frontend build-db build-backend clear-build generate-db clean-run run bundle

export CGO_ENABLED ?= 1

ifeq ($(OS),Windows_NT)
  BINARY := vinyl.exe
  ZIP_CMD = powershell -NoProfile -Command "Compress-Archive -Force -Path '$(BINARY)', 'files' -DestinationPath 'release.zip'"
ifneq ($(or $(MSYSTEM),$(findstring /,$(SHELL))),)
  RUN_BINARY := ./$(BINARY)
  FIX_PATH = $(1)
  RM_RF = rm -rf "$(1)"
  RM_F = rm -f "$(1)"
else
  SHELL := cmd.exe
  RUN_BINARY := .\$(BINARY)
  FIX_PATH = $(subst /,\,$(1))
  RM_RF = if exist "$(call FIX_PATH,$(1))" rmdir /s /q "$(call FIX_PATH,$(1))"
  RM_F = if exist "$(call FIX_PATH,$(1))" del /f /q "$(call FIX_PATH,$(1))"
endif
else
  BINARY := vinyl
  RUN_BINARY := ./$(BINARY)
  FIX_PATH = $(1)
  RM_RF = rm -rf "$(1)"
  RM_F = rm -f "$(1)"
  ZIP_CMD = zip -r release.zip $(BINARY) files/
endif

generate-db:
	cd backend && sqlc generate

# clear build files if they exist
clear-build:
	$(call RM_RF,files/dist)
	$(call RM_F,vinyl)
	$(call RM_F,vinyl.exe)
	$(call RM_F,files/database.db)

build-frontend:
	cd frontend && pnpm vite build --outDir ../files/dist/

build-db:
	sqlite3 $(call FIX_PATH,files/database.db) < $(call FIX_PATH,backend/schema/schema.sql)

build-backend:
	cd backend && go build -o ../$(BINARY)

# unified cross-platform final build
build:
	$(MAKE) clear-build
	$(MAKE) build-frontend
	$(MAKE) build-db
	$(MAKE) build-backend
	$(RUN_BINARY) -ingest -source=local

clean-run:
	$(MAKE) clear-build
	$(MAKE) build-frontend
	$(MAKE) build-db
	cd backend && go run . -media-path=../files -ingest -source=local
	cd backend && go run . -media-path=../files

run:
	cd backend && go run . -media-path=../files

# NOTE: this is used for dev and should not be used for prod
bundle:
	$(call RM_F,release.zip)
	$(ZIP_CMD)
