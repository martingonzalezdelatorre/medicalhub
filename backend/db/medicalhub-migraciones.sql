IF OBJECT_ID(N'[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022134939_Inicial'
)
BEGIN
    CREATE TABLE [Organizaciones] (
        [Id] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(200) NOT NULL,
        [ZonaHoraria] nvarchar(64) NOT NULL,
        [Activa] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_Organizaciones] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022134939_Inicial'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Organizaciones_Nombre] ON [Organizaciones] ([Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022134939_Inicial'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261022134939_Inicial', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    ALTER TABLE [Organizaciones] ADD [MfaObligatorio] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE TABLE [EventosSeguridad] (
        [Id] uniqueidentifier NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [UsuarioId] uniqueidentifier NULL,
        [Tipo] nvarchar(40) NOT NULL,
        [Email] nvarchar(254) NULL,
        [Ip] nvarchar(64) NULL,
        [Detalle] nvarchar(500) NULL,
        [Fecha] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_EventosSeguridad] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE TABLE [RegistrosAuditoria] (
        [Id] uniqueidentifier NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [UsuarioId] uniqueidentifier NULL,
        [Entidad] nvarchar(100) NOT NULL,
        [EntidadId] nvarchar(64) NOT NULL,
        [Accion] nvarchar(30) NOT NULL,
        [Cambios] nvarchar(max) NULL,
        [IdCorrelacion] nvarchar(64) NULL,
        [Fecha] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_RegistrosAuditoria] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE TABLE [TokensRefresco] (
        [Id] uniqueidentifier NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        [FamiliaId] uniqueidentifier NOT NULL,
        [HashToken] nvarchar(64) NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [Expira] datetimeoffset NOT NULL,
        [RevocadoEn] datetimeoffset NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_TokensRefresco] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE TABLE [Usuarios] (
        [Id] uniqueidentifier NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [Email] nvarchar(254) NOT NULL,
        [NombreCompleto] nvarchar(200) NOT NULL,
        [HashContrasena] nvarchar(512) NOT NULL,
        [Activo] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [IntentosFallidos] int NOT NULL,
        [BloqueadoHasta] datetimeoffset NULL,
        [MfaActivado] bit NOT NULL,
        [MfaSecretoProtegido] nvarchar(1024) NULL,
        [MfaUltimoPaso] bigint NOT NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_Usuarios] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE TABLE [UsuarioRoles] (
        [Rol] nvarchar(40) NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_UsuarioRoles] PRIMARY KEY ([UsuarioId], [Rol]),
        CONSTRAINT [FK_UsuarioRoles_Usuarios_UsuarioId] FOREIGN KEY ([UsuarioId]) REFERENCES [Usuarios] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_EventosSeguridad_Fecha] ON [EventosSeguridad] ([Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_EventosSeguridad_UsuarioId] ON [EventosSeguridad] ([UsuarioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_RegistrosAuditoria_Entidad_EntidadId] ON [RegistrosAuditoria] ([Entidad], [EntidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_RegistrosAuditoria_OrganizacionId_Fecha] ON [RegistrosAuditoria] ([OrganizacionId], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_TokensRefresco_FamiliaId] ON [TokensRefresco] ([FamiliaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE UNIQUE INDEX [IX_TokensRefresco_HashToken] ON [TokensRefresco] ([HashToken]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_TokensRefresco_UsuarioId] ON [TokensRefresco] ([UsuarioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Usuarios_Email] ON [Usuarios] ([Email]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    CREATE INDEX [IX_Usuarios_OrganizacionId] ON [Usuarios] ([OrganizacionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022140426_IdentidadYMultiempresa'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261022140426_IdentidadYMultiempresa', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [CategoriasProfesionales] (
        [Id] uniqueidentifier NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [Nombre] nvarchar(120) NOT NULL,
        [Descripcion] nvarchar(500) NULL,
        [Activa] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        CONSTRAINT [PK_CategoriasProfesionales] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [Centros] (
        [Id] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(200) NOT NULL,
        [Tipo] nvarchar(30) NOT NULL,
        [Direccion] nvarchar(300) NULL,
        [ZonaHoraria] nvarchar(64) NOT NULL,
        [Activo] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Centros] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [Competencias] (
        [Id] uniqueidentifier NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [Nombre] nvarchar(120) NOT NULL,
        [Descripcion] nvarchar(500) NULL,
        [Activa] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        CONSTRAINT [PK_Competencias] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [Especialidades] (
        [Id] uniqueidentifier NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        [Nombre] nvarchar(120) NOT NULL,
        [Descripcion] nvarchar(500) NULL,
        [Activa] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        CONSTRAINT [PK_Especialidades] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [Profesionales] (
        [Id] uniqueidentifier NOT NULL,
        [UsuarioId] uniqueidentifier NULL,
        [Nombre] nvarchar(100) NOT NULL,
        [Apellidos] nvarchar(150) NOT NULL,
        [Email] nvarchar(254) NULL,
        [Telefono] nvarchar(30) NULL,
        [NumeroColegiado] nvarchar(30) NULL,
        [CategoriaId] uniqueidentifier NOT NULL,
        [Activo] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Profesionales] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Profesionales_CategoriasProfesionales_CategoriaId] FOREIGN KEY ([CategoriaId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [CentroResponsables] (
        [UsuarioId] uniqueidentifier NOT NULL,
        [CentroId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_CentroResponsables] PRIMARY KEY ([CentroId], [UsuarioId]),
        CONSTRAINT [FK_CentroResponsables_Centros_CentroId] FOREIGN KEY ([CentroId]) REFERENCES [Centros] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [Servicios] (
        [Id] uniqueidentifier NOT NULL,
        [CentroId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(200) NOT NULL,
        [Descripcion] nvarchar(1000) NULL,
        [CoordinadorUsuarioId] uniqueidentifier NULL,
        [ConfiguracionReglas] nvarchar(4000) NULL,
        [Activo] bit NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Servicios] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Servicios_Centros_CentroId] FOREIGN KEY ([CentroId]) REFERENCES [Centros] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [ProfesionalCompetencias] (
        [CompetenciaId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [VigenteHasta] date NULL,
        CONSTRAINT [PK_ProfesionalCompetencias] PRIMARY KEY ([ProfesionalId], [CompetenciaId]),
        CONSTRAINT [FK_ProfesionalCompetencias_Competencias_CompetenciaId] FOREIGN KEY ([CompetenciaId]) REFERENCES [Competencias] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ProfesionalCompetencias_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [ProfesionalEspecialidades] (
        [EspecialidadId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_ProfesionalEspecialidades] PRIMARY KEY ([ProfesionalId], [EspecialidadId]),
        CONSTRAINT [FK_ProfesionalEspecialidades_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ProfesionalEspecialidades_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [ProfesionalServicios] (
        [ServicioId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_ProfesionalServicios] PRIMARY KEY ([ProfesionalId], [ServicioId]),
        CONSTRAINT [FK_ProfesionalServicios_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ProfesionalServicios_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [ServicioCategorias] (
        [CategoriaProfesionalId] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_ServicioCategorias] PRIMARY KEY ([ServicioId], [CategoriaProfesionalId]),
        CONSTRAINT [FK_ServicioCategorias_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ServicioCategorias_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [ServicioCompetencias] (
        [CompetenciaId] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_ServicioCompetencias] PRIMARY KEY ([ServicioId], [CompetenciaId]),
        CONSTRAINT [FK_ServicioCompetencias_Competencias_CompetenciaId] FOREIGN KEY ([CompetenciaId]) REFERENCES [Competencias] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ServicioCompetencias_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [TiposTurno] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(100) NOT NULL,
        [HoraInicio] time NOT NULL,
        [HoraFin] time NOT NULL,
        [EsGuardia] bit NOT NULL,
        [Activo] bit NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_TiposTurno] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TiposTurno_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE TABLE [RequisitosCobertura] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [TipoTurnoId] uniqueidentifier NOT NULL,
        [NumeroProfesionales] int NOT NULL,
        [CategoriaProfesionalId] uniqueidentifier NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_RequisitosCobertura] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RequisitosCobertura_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RequisitosCobertura_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RequisitosCobertura_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_CategoriasProfesionales_OrganizacionId_Nombre] ON [CategoriasProfesionales] ([OrganizacionId], [Nombre]) WHERE [OrganizacionId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_CentroResponsables_UsuarioId] ON [CentroResponsables] ([UsuarioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Centros_OrganizacionId_Nombre] ON [Centros] ([OrganizacionId], [Nombre]) WHERE [OrganizacionId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Competencias_OrganizacionId_Nombre] ON [Competencias] ([OrganizacionId], [Nombre]) WHERE [OrganizacionId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Especialidades_OrganizacionId_Nombre] ON [Especialidades] ([OrganizacionId], [Nombre]) WHERE [OrganizacionId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_ProfesionalCompetencias_CompetenciaId] ON [ProfesionalCompetencias] ([CompetenciaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_Profesionales_CategoriaId] ON [Profesionales] ([CategoriaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_Profesionales_OrganizacionId_Apellidos_Nombre] ON [Profesionales] ([OrganizacionId], [Apellidos], [Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Profesionales_OrganizacionId_NumeroColegiado] ON [Profesionales] ([OrganizacionId], [NumeroColegiado]) WHERE [NumeroColegiado] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Profesionales_UsuarioId] ON [Profesionales] ([UsuarioId]) WHERE [UsuarioId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_ProfesionalEspecialidades_EspecialidadId] ON [ProfesionalEspecialidades] ([EspecialidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_ProfesionalServicios_ServicioId] ON [ProfesionalServicios] ([ServicioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_RequisitosCobertura_CategoriaProfesionalId] ON [RequisitosCobertura] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_RequisitosCobertura_ServicioId] ON [RequisitosCobertura] ([ServicioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_RequisitosCobertura_TipoTurnoId_CategoriaProfesionalId] ON [RequisitosCobertura] ([TipoTurnoId], [CategoriaProfesionalId]) WHERE [CategoriaProfesionalId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_ServicioCategorias_CategoriaProfesionalId] ON [ServicioCategorias] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE INDEX [IX_ServicioCompetencias_CompetenciaId] ON [ServicioCompetencias] ([CompetenciaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Servicios_CentroId_Nombre] ON [Servicios] ([CentroId], [Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    CREATE UNIQUE INDEX [IX_TiposTurno_ServicioId_Nombre] ON [TiposTurno] ([ServicioId], [Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022142935_CatalogosEstructuraProfesionales'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261022142935_CatalogosEstructuraProfesionales', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [Cuadrantes] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(150) NOT NULL,
        [Desde] date NOT NULL,
        [Hasta] date NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [Version] int NOT NULL,
        [FechaPublicacion] datetimeoffset NULL,
        [PublicadoPorUsuarioId] uniqueidentifier NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Cuadrantes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Cuadrantes_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [PlantillasCuadrante] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(150) NOT NULL,
        [DiasPeriodo] int NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_PlantillasCuadrante] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PlantillasCuadrante_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [Turnos] (
        [Id] uniqueidentifier NOT NULL,
        [CuadranteId] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [TipoTurnoId] uniqueidentifier NOT NULL,
        [Fecha] date NOT NULL,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Turnos] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Turnos_Cuadrantes_CuadranteId] FOREIGN KEY ([CuadranteId]) REFERENCES [Cuadrantes] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Turnos_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Turnos_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [VersionesCuadrante] (
        [Id] uniqueidentifier NOT NULL,
        [CuadranteId] uniqueidentifier NOT NULL,
        [Numero] int NOT NULL,
        [FechaPublicacion] datetimeoffset NOT NULL,
        [UsuarioId] uniqueidentifier NULL,
        [TotalTurnos] int NOT NULL,
        [PlazasTotales] int NOT NULL,
        [PlazasCubiertas] int NOT NULL,
        [ContenidoJson] nvarchar(max) NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_VersionesCuadrante] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_VersionesCuadrante_Cuadrantes_CuadranteId] FOREIGN KEY ([CuadranteId]) REFERENCES [Cuadrantes] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [PlantillaLineas] (
        [Id] int NOT NULL IDENTITY,
        [DiaOffset] int NOT NULL,
        [TipoTurnoId] uniqueidentifier NOT NULL,
        [NumeroPlazas] int NOT NULL,
        [CategoriaProfesionalId] uniqueidentifier NULL,
        [PlantillaId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_PlantillaLineas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PlantillaLineas_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PlantillaLineas_PlantillasCuadrante_PlantillaId] FOREIGN KEY ([PlantillaId]) REFERENCES [PlantillasCuadrante] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_PlantillaLineas_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [NecesidadesCobertura] (
        [Id] uniqueidentifier NOT NULL,
        [TurnoId] uniqueidentifier NOT NULL,
        [NumeroPlazas] int NOT NULL,
        [CategoriaProfesionalId] uniqueidentifier NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_NecesidadesCobertura] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_NecesidadesCobertura_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_NecesidadesCobertura_Turnos_TurnoId] FOREIGN KEY ([TurnoId]) REFERENCES [Turnos] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE TABLE [Asignaciones] (
        [Id] uniqueidentifier NOT NULL,
        [NecesidadId] uniqueidentifier NOT NULL,
        [TurnoId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Estado] nvarchar(25) NOT NULL,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NOT NULL,
        [FechaAsignacion] datetimeoffset NOT NULL,
        [AsignadoPorUsuarioId] uniqueidentifier NULL,
        [FechaCancelacion] datetimeoffset NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Asignaciones] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Asignaciones_NecesidadesCobertura_NecesidadId] FOREIGN KEY ([NecesidadId]) REFERENCES [NecesidadesCobertura] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Asignaciones_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Asignaciones_Turnos_TurnoId] FOREIGN KEY ([TurnoId]) REFERENCES [Turnos] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Asignaciones_NecesidadId_ProfesionalId] ON [Asignaciones] ([NecesidadId], [ProfesionalId]) WHERE [Estado] <> ''Cancelada''');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Asignaciones_ProfesionalId_InicioUtc_FinUtc] ON [Asignaciones] ([ProfesionalId], [InicioUtc], [FinUtc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Asignaciones_TurnoId] ON [Asignaciones] ([TurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Cuadrantes_ServicioId_Desde_Hasta] ON [Cuadrantes] ([ServicioId], [Desde], [Hasta]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_NecesidadesCobertura_CategoriaProfesionalId] ON [NecesidadesCobertura] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_NecesidadesCobertura_TurnoId_CategoriaProfesionalId] ON [NecesidadesCobertura] ([TurnoId], [CategoriaProfesionalId]) WHERE [CategoriaProfesionalId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_PlantillaLineas_CategoriaProfesionalId] ON [PlantillaLineas] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_PlantillaLineas_PlantillaId] ON [PlantillaLineas] ([PlantillaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_PlantillaLineas_TipoTurnoId] ON [PlantillaLineas] ([TipoTurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE UNIQUE INDEX [IX_PlantillasCuadrante_ServicioId_Nombre] ON [PlantillasCuadrante] ([ServicioId], [Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Turnos_CuadranteId_TipoTurnoId_Fecha] ON [Turnos] ([CuadranteId], [TipoTurnoId], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Turnos_OrganizacionId_Fecha] ON [Turnos] ([OrganizacionId], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Turnos_ServicioId_InicioUtc] ON [Turnos] ([ServicioId], [InicioUtc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE INDEX [IX_Turnos_TipoTurnoId] ON [Turnos] ([TipoTurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    CREATE UNIQUE INDEX [IX_VersionesCuadrante_CuadranteId_Numero] ON [VersionesCuadrante] ([CuadranteId], [Numero]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022145422_CuadrantesTurnosAsignaciones'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261022145422_CuadrantesTurnosAsignaciones', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE TABLE [ExcepcionesRegla] (
        [Id] uniqueidentifier NOT NULL,
        [AsignacionId] uniqueidentifier NOT NULL,
        [TurnoId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [ClaveRegla] nvarchar(60) NOT NULL,
        [Codigo] nvarchar(60) NOT NULL,
        [ReglaId] uniqueidentifier NULL,
        [Mensaje] nvarchar(500) NOT NULL,
        [Justificacion] nvarchar(1000) NOT NULL,
        [AutorizadaPorUsuarioId] uniqueidentifier NOT NULL,
        [Fecha] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_ExcepcionesRegla] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ExcepcionesRegla_Asignaciones_AsignacionId] FOREIGN KEY ([AsignacionId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ExcepcionesRegla_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ExcepcionesRegla_Turnos_TurnoId] FOREIGN KEY ([TurnoId]) REFERENCES [Turnos] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE TABLE [ReglasPlanificacion] (
        [Id] uniqueidentifier NOT NULL,
        [Tipo] nvarchar(40) NOT NULL,
        [Nombre] nvarchar(150) NOT NULL,
        [Descripcion] nvarchar(500) NULL,
        [ServicioId] uniqueidentifier NULL,
        [Severidad] nvarchar(20) NOT NULL,
        [Activa] bit NOT NULL,
        [PermiteExcepcion] bit NOT NULL,
        [ExcepcionRequiereAdministrador] bit NOT NULL,
        [ParametrosJson] nvarchar(2000) NULL,
        [Fundamento] nvarchar(1000) NULL,
        [RevisadaEl] datetimeoffset NULL,
        [RevisadaPorUsuarioId] uniqueidentifier NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_ReglasPlanificacion] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ReglasPlanificacion_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE UNIQUE INDEX [IX_ExcepcionesRegla_AsignacionId_ClaveRegla] ON [ExcepcionesRegla] ([AsignacionId], [ClaveRegla]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE INDEX [IX_ExcepcionesRegla_OrganizacionId_Fecha] ON [ExcepcionesRegla] ([OrganizacionId], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE INDEX [IX_ExcepcionesRegla_ProfesionalId] ON [ExcepcionesRegla] ([ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE INDEX [IX_ExcepcionesRegla_TurnoId] ON [ExcepcionesRegla] ([TurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE INDEX [IX_ReglasPlanificacion_OrganizacionId_Tipo] ON [ReglasPlanificacion] ([OrganizacionId], [Tipo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    CREATE INDEX [IX_ReglasPlanificacion_ServicioId] ON [ReglasPlanificacion] ([ServicioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261022153317_ReglasYExcepciones'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261022153317_ReglasYExcepciones', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    ALTER TABLE [Asignaciones] ADD [MotivoCancelacion] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE TABLE [Ausencias] (
        [Id] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Tipo] nvarchar(30) NOT NULL,
        [Desde] date NOT NULL,
        [Hasta] date NOT NULL,
        [Comentario] nvarchar(300) NULL,
        [Estado] nvarchar(20) NOT NULL,
        [SolicitadaPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaSolicitud] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Ausencias] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Ausencias_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE TABLE [Disponibilidades] (
        [Id] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Tipo] nvarchar(20) NOT NULL,
        [Desde] date NOT NULL,
        [Hasta] date NOT NULL,
        [Dias] int NOT NULL,
        [TipoTurnoId] uniqueidentifier NULL,
        [Comentario] nvarchar(300) NULL,
        [Estado] nvarchar(20) NOT NULL,
        [DeclaradaPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaDeclaracion] datetimeoffset NOT NULL,
        [DecididaPorUsuarioId] uniqueidentifier NULL,
        [FechaDecision] datetimeoffset NULL,
        [MotivoDecision] nvarchar(500) NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Disponibilidades] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Disponibilidades_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Disponibilidades_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE TABLE [DecisionesAusencia] (
        [Id] uniqueidentifier NOT NULL,
        [AusenciaId] uniqueidentifier NOT NULL,
        [Decision] nvarchar(20) NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        [Fecha] datetimeoffset NOT NULL,
        [Motivo] nvarchar(500) NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_DecisionesAusencia] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_DecisionesAusencia_Ausencias_AusenciaId] FOREIGN KEY ([AusenciaId]) REFERENCES [Ausencias] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE TABLE [Vacantes] (
        [Id] uniqueidentifier NOT NULL,
        [NecesidadId] uniqueidentifier NOT NULL,
        [TurnoId] uniqueidentifier NOT NULL,
        [AsignacionOriginalId] uniqueidentifier NOT NULL,
        [ProfesionalAusenteId] uniqueidentifier NOT NULL,
        [AusenciaId] uniqueidentifier NULL,
        [Motivo] nvarchar(200) NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [FechaCierre] datetimeoffset NULL,
        [AsignacionCubiertaId] uniqueidentifier NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Vacantes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Vacantes_Asignaciones_AsignacionOriginalId] FOREIGN KEY ([AsignacionOriginalId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Vacantes_Ausencias_AusenciaId] FOREIGN KEY ([AusenciaId]) REFERENCES [Ausencias] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Vacantes_NecesidadesCobertura_NecesidadId] FOREIGN KEY ([NecesidadId]) REFERENCES [NecesidadesCobertura] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Vacantes_Profesionales_ProfesionalAusenteId] FOREIGN KEY ([ProfesionalAusenteId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Vacantes_Turnos_TurnoId] FOREIGN KEY ([TurnoId]) REFERENCES [Turnos] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Ausencias_OrganizacionId_Estado] ON [Ausencias] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Ausencias_ProfesionalId_Desde_Hasta] ON [Ausencias] ([ProfesionalId], [Desde], [Hasta]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_DecisionesAusencia_AusenciaId] ON [DecisionesAusencia] ([AusenciaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Disponibilidades_OrganizacionId_Estado] ON [Disponibilidades] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Disponibilidades_ProfesionalId_Desde_Hasta] ON [Disponibilidades] ([ProfesionalId], [Desde], [Hasta]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Disponibilidades_TipoTurnoId] ON [Disponibilidades] ([TipoTurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Vacantes_AsignacionOriginalId] ON [Vacantes] ([AsignacionOriginalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Vacantes_AusenciaId] ON [Vacantes] ([AusenciaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Vacantes_NecesidadId] ON [Vacantes] ([NecesidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Vacantes_OrganizacionId_Estado] ON [Vacantes] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Vacantes_ProfesionalAusenteId] ON [Vacantes] ([ProfesionalAusenteId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    CREATE INDEX [IX_Vacantes_TurnoId] ON [Vacantes] ([TurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023070301_AusenciasDisponibilidadVacantes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261023070301_AusenciasDisponibilidadVacantes', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE TABLE [Notificaciones] (
        [Id] uniqueidentifier NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        [Tipo] nvarchar(30) NOT NULL,
        [Titulo] nvarchar(150) NOT NULL,
        [Mensaje] nvarchar(500) NOT NULL,
        [EntidadId] uniqueidentifier NULL,
        [Fecha] datetimeoffset NOT NULL,
        [FechaLectura] datetimeoffset NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Notificaciones] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE TABLE [OfertasSustitucion] (
        [Id] uniqueidentifier NOT NULL,
        [VacanteId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [OfrecidaPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaOferta] datetimeoffset NOT NULL,
        [Caduca] datetimeoffset NULL,
        [FechaRespuesta] datetimeoffset NULL,
        [MotivoRespuesta] nvarchar(300) NULL,
        [FechaDecision] datetimeoffset NULL,
        [DecididaPorUsuarioId] uniqueidentifier NULL,
        [MotivoDecision] nvarchar(300) NULL,
        [AsignacionId] uniqueidentifier NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_OfertasSustitucion] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_OfertasSustitucion_Asignaciones_AsignacionId] FOREIGN KEY ([AsignacionId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_OfertasSustitucion_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_OfertasSustitucion_Vacantes_VacanteId] FOREIGN KEY ([VacanteId]) REFERENCES [Vacantes] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE INDEX [IX_Notificaciones_UsuarioId_FechaLectura_Fecha] ON [Notificaciones] ([UsuarioId], [FechaLectura], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE INDEX [IX_OfertasSustitucion_AsignacionId] ON [OfertasSustitucion] ([AsignacionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE INDEX [IX_OfertasSustitucion_OrganizacionId_Estado] ON [OfertasSustitucion] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE INDEX [IX_OfertasSustitucion_ProfesionalId_Estado] ON [OfertasSustitucion] ([ProfesionalId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    CREATE INDEX [IX_OfertasSustitucion_VacanteId_ProfesionalId] ON [OfertasSustitucion] ([VacanteId], [ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023074056_OfertasYNotificaciones'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261023074056_OfertasYNotificaciones', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE TABLE [RegistrosHoras] (
        [Id] uniqueidentifier NOT NULL,
        [AsignacionId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [InicioRealUtc] datetimeoffset NOT NULL,
        [FinRealUtc] datetimeoffset NOT NULL,
        [RegistradoPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaRegistro] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_RegistrosHoras] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RegistrosHoras_Asignaciones_AsignacionId] FOREIGN KEY ([AsignacionId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_RegistrosHoras_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE TABLE [AjustesHoras] (
        [Id] uniqueidentifier NOT NULL,
        [RegistroHorasId] uniqueidentifier NOT NULL,
        [Minutos] int NOT NULL,
        [Motivo] nvarchar(300) NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        [Fecha] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_AjustesHoras] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AjustesHoras_RegistrosHoras_RegistroHorasId] FOREIGN KEY ([RegistroHorasId]) REFERENCES [RegistrosHoras] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE INDEX [IX_AjustesHoras_RegistroHorasId] ON [AjustesHoras] ([RegistroHorasId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE UNIQUE INDEX [IX_RegistrosHoras_AsignacionId] ON [RegistrosHoras] ([AsignacionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE INDEX [IX_RegistrosHoras_OrganizacionId_ProfesionalId] ON [RegistrosHoras] ([OrganizacionId], [ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    CREATE INDEX [IX_RegistrosHoras_ProfesionalId] ON [RegistrosHoras] ([ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023080824_HorasEInformes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261023080824_HorasEInformes', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    ALTER TABLE [Centros] ADD [Latitud] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    ALTER TABLE [Centros] ADD [Longitud] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    ALTER TABLE [Centros] ADD [RadioMetros] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    CREATE TABLE [Fichajes] (
        [Id] uniqueidentifier NOT NULL,
        [AsignacionId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NULL,
        [EntradaLatitud] float NULL,
        [EntradaLongitud] float NULL,
        [EntradaPrecisionMetros] float NULL,
        [EntradaFueraDeZona] bit NULL,
        [SalidaLatitud] float NULL,
        [SalidaLongitud] float NULL,
        [SalidaPrecisionMetros] float NULL,
        [SalidaFueraDeZona] bit NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Fichajes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Fichajes_Asignaciones_AsignacionId] FOREIGN KEY ([AsignacionId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Fichajes_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    CREATE TABLE [PausasFichaje] (
        [Id] int NOT NULL IDENTITY,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NULL,
        [FichajeId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_PausasFichaje] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PausasFichaje_Fichajes_FichajeId] FOREIGN KEY ([FichajeId]) REFERENCES [Fichajes] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    CREATE INDEX [IX_Fichajes_AsignacionId] ON [Fichajes] ([AsignacionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    CREATE INDEX [IX_Fichajes_OrganizacionId_ProfesionalId_InicioUtc] ON [Fichajes] ([OrganizacionId], [ProfesionalId], [InicioUtc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Fichajes_ProfesionalId] ON [Fichajes] ([ProfesionalId]) WHERE [Estado] IN (''EnCurso'', ''EnPausa'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    CREATE INDEX [IX_PausasFichaje_FichajeId] ON [PausasFichaje] ([FichajeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261023130735_Fichajes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261023130735_Fichajes', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261026111359_DisponibilidadPorHospital'
)
BEGIN
    ALTER TABLE [Disponibilidades] ADD [CentroId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261026111359_DisponibilidadPorHospital'
)
BEGIN
    CREATE INDEX [IX_Disponibilidades_CentroId] ON [Disponibilidades] ([CentroId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261026111359_DisponibilidadPorHospital'
)
BEGIN
    ALTER TABLE [Disponibilidades] ADD CONSTRAINT [FK_Disponibilidades_Centros_CentroId] FOREIGN KEY ([CentroId]) REFERENCES [Centros] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261026111359_DisponibilidadPorHospital'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261026111359_DisponibilidadPorHospital', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030112633_TarifasTurno'
)
BEGIN
    CREATE TABLE [TarifasTurno] (
        [Id] uniqueidentifier NOT NULL,
        [TipoTurnoId] uniqueidentifier NOT NULL,
        [CategoriaProfesionalId] uniqueidentifier NOT NULL,
        [Importe] decimal(12,2) NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_TarifasTurno] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TarifasTurno_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_TarifasTurno_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030112633_TarifasTurno'
)
BEGIN
    CREATE INDEX [IX_TarifasTurno_CategoriaProfesionalId] ON [TarifasTurno] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030112633_TarifasTurno'
)
BEGIN
    CREATE UNIQUE INDEX [IX_TarifasTurno_TipoTurnoId_CategoriaProfesionalId] ON [TarifasTurno] ([TipoTurnoId], [CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261030112633_TarifasTurno'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261030112633_TarifasTurno', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103100000_DisponibilidadHoraDesde'
)
BEGIN
    ALTER TABLE [Disponibilidades] ADD [HoraDesde] time NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103100000_DisponibilidadHoraDesde'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261103100000_DisponibilidadHoraDesde', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    DECLARE @var nvarchar(max);
    SELECT @var = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Fichajes]') AND [c].[name] = N'AsignacionId');
    IF @var IS NOT NULL EXEC(N'ALTER TABLE [Fichajes] DROP CONSTRAINT ' + @var + ';');
    ALTER TABLE [Fichajes] ALTER COLUMN [AsignacionId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    ALTER TABLE [Fichajes] ADD [ServicioId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE TABLE [TarifasHora] (
        [Id] uniqueidentifier NOT NULL,
        [CategoriaProfesionalId] uniqueidentifier NOT NULL,
        [ImportePorHora] decimal(10,2) NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_TarifasHora] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TarifasHora_CategoriasProfesionales_CategoriaProfesionalId] FOREIGN KEY ([CategoriaProfesionalId]) REFERENCES [CategoriasProfesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE TABLE [TurnosExtra] (
        [Id] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [Fecha] date NOT NULL,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NOT NULL,
        [MinutosDescontados] int NOT NULL,
        [Origen] nvarchar(20) NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [Motivo] nvarchar(300) NULL,
        [FichajeId] uniqueidentifier NULL,
        [SolicitadoPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaSolicitud] datetimeoffset NOT NULL,
        [ResueltoPorUsuarioId] uniqueidentifier NULL,
        [FechaResolucion] datetimeoffset NULL,
        [MotivoResolucion] nvarchar(300) NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_TurnosExtra] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_TurnosExtra_Fichajes_FichajeId] FOREIGN KEY ([FichajeId]) REFERENCES [Fichajes] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_TurnosExtra_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_TurnosExtra_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE INDEX [IX_TarifasHora_CategoriaProfesionalId] ON [TarifasHora] ([CategoriaProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_TarifasHora_OrganizacionId_CategoriaProfesionalId] ON [TarifasHora] ([OrganizacionId], [CategoriaProfesionalId]) WHERE [OrganizacionId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_TurnosExtra_FichajeId] ON [TurnosExtra] ([FichajeId]) WHERE [FichajeId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE INDEX [IX_TurnosExtra_OrganizacionId_Estado] ON [TurnosExtra] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE INDEX [IX_TurnosExtra_OrganizacionId_ProfesionalId_InicioUtc] ON [TurnosExtra] ([OrganizacionId], [ProfesionalId], [InicioUtc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE INDEX [IX_TurnosExtra_ProfesionalId] ON [TurnosExtra] ([ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    CREATE INDEX [IX_TurnosExtra_ServicioId] ON [TurnosExtra] ([ServicioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261103111140_TurnosExtraYTarifaHora'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261103111140_TurnosExtraYTarifaHora', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261126121035_RestablecimientoContrasena'
)
BEGIN
    CREATE TABLE [TokensRestablecimiento] (
        [Id] uniqueidentifier NOT NULL,
        [UsuarioId] uniqueidentifier NOT NULL,
        [HashToken] nvarchar(64) NOT NULL,
        [FechaCreacion] datetimeoffset NOT NULL,
        [Expira] datetimeoffset NOT NULL,
        [UsadoEn] datetimeoffset NULL,
        [VersionFila] rowversion NOT NULL,
        CONSTRAINT [PK_TokensRestablecimiento] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261126121035_RestablecimientoContrasena'
)
BEGIN
    CREATE UNIQUE INDEX [IX_TokensRestablecimiento_HashToken] ON [TokensRestablecimiento] ([HashToken]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261126121035_RestablecimientoContrasena'
)
BEGIN
    CREATE INDEX [IX_TokensRestablecimiento_UsuarioId_FechaCreacion] ON [TokensRestablecimiento] ([UsuarioId], [FechaCreacion]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261126121035_RestablecimientoContrasena'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261126121035_RestablecimientoContrasena', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [TurnosExtra] DROP CONSTRAINT [FK_TurnosExtra_Fichajes_FichajeId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DROP TABLE [PausasFichaje];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DROP TABLE [Fichajes];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DROP INDEX [IX_TurnosExtra_FichajeId] ON [TurnosExtra];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DECLARE @var1 nvarchar(max);
    SELECT @var1 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[TurnosExtra]') AND [c].[name] = N'FichajeId');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [TurnosExtra] DROP CONSTRAINT ' + @var1 + ';');
    ALTER TABLE [TurnosExtra] DROP COLUMN [FichajeId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DECLARE @var2 nvarchar(max);
    SELECT @var2 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[TurnosExtra]') AND [c].[name] = N'MinutosDescontados');
    IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [TurnosExtra] DROP CONSTRAINT ' + @var2 + ';');
    ALTER TABLE [TurnosExtra] DROP COLUMN [MinutosDescontados];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DECLARE @var3 nvarchar(max);
    SELECT @var3 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Centros]') AND [c].[name] = N'Latitud');
    IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [Centros] DROP CONSTRAINT ' + @var3 + ';');
    ALTER TABLE [Centros] DROP COLUMN [Latitud];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DECLARE @var4 nvarchar(max);
    SELECT @var4 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Centros]') AND [c].[name] = N'Longitud');
    IF @var4 IS NOT NULL EXEC(N'ALTER TABLE [Centros] DROP CONSTRAINT ' + @var4 + ';');
    ALTER TABLE [Centros] DROP COLUMN [Longitud];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    DECLARE @var5 nvarchar(max);
    SELECT @var5 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Centros]') AND [c].[name] = N'RadioMetros');
    IF @var5 IS NOT NULL EXEC(N'ALTER TABLE [Centros] DROP CONSTRAINT ' + @var5 + ';');
    ALTER TABLE [Centros] DROP COLUMN [RadioMetros];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [TiposTurno] ADD [Color] nvarchar(7) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [TiposTurno] ADD [DescansoMinutos] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [TiposTurno] ADD [DiasSemana] int NOT NULL DEFAULT 127;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [TiposTurno] ADD [Naturaleza] nvarchar(30) NOT NULL DEFAULT N'Ordinario';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    EXEC(N'UPDATE TiposTurno SET Naturaleza = ''GuardiaPresencia'' WHERE EsGuardia = 1')
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [FechaIncorporacion] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [HorasObjetivoMes] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [JornadaHorasSemana] decimal(5,2) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [Observaciones] nvarchar(2000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [Preferencias] nvarchar(1000) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [Situacion] nvarchar(20) NOT NULL DEFAULT N'Activo';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [TipoContrato] nvarchar(100) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    CREATE TABLE [LecturasCuadrante] (
        [Id] uniqueidentifier NOT NULL,
        [CuadranteId] uniqueidentifier NOT NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Version] int NOT NULL,
        [Fecha] datetimeoffset NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_LecturasCuadrante] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LecturasCuadrante_Cuadrantes_CuadranteId] FOREIGN KEY ([CuadranteId]) REFERENCES [Cuadrantes] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LecturasCuadrante_CuadranteId_ProfesionalId_Version] ON [LecturasCuadrante] ([CuadranteId], [ProfesionalId], [Version]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209152505_FichaTurnosPortalYSinFichaje'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209152505_FichaTurnosPortalYSinFichaje', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209153332_SaldoVacaciones'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [DiasVacacionesAnio] int NOT NULL DEFAULT 22;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209153332_SaldoVacaciones'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209153332_SaldoVacaciones', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209160211_DocumentoProfesional'
)
BEGIN
    ALTER TABLE [Profesionales] ADD [Documento] nvarchar(12) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209160211_DocumentoProfesional'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209160211_DocumentoProfesional', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    ALTER TABLE [Organizaciones] ADD [AprobacionAutomaticaCambios] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE TABLE [CambiosTurno] (
        [Id] uniqueidentifier NOT NULL,
        [SolicitanteId] uniqueidentifier NOT NULL,
        [CompaneroId] uniqueidentifier NOT NULL,
        [AsignacionOrigenId] uniqueidentifier NOT NULL,
        [AsignacionDestinoId] uniqueidentifier NULL,
        [Estado] nvarchar(24) NOT NULL,
        [Motivo] nvarchar(300) NULL,
        [FechaSolicitud] datetimeoffset NOT NULL,
        [FechaRespuesta] datetimeoffset NULL,
        [MotivoRespuesta] nvarchar(300) NULL,
        [FechaDecision] datetimeoffset NULL,
        [DecididoPorUsuarioId] uniqueidentifier NULL,
        [MotivoDecision] nvarchar(300) NULL,
        [AprobadoAutomaticamente] bit NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_CambiosTurno] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_CambiosTurno_Asignaciones_AsignacionDestinoId] FOREIGN KEY ([AsignacionDestinoId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CambiosTurno_Asignaciones_AsignacionOrigenId] FOREIGN KEY ([AsignacionOrigenId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CambiosTurno_Profesionales_CompaneroId] FOREIGN KEY ([CompaneroId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CambiosTurno_Profesionales_SolicitanteId] FOREIGN KEY ([SolicitanteId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE INDEX [IX_CambiosTurno_AsignacionDestinoId] ON [CambiosTurno] ([AsignacionDestinoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE INDEX [IX_CambiosTurno_AsignacionOrigenId] ON [CambiosTurno] ([AsignacionOrigenId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE INDEX [IX_CambiosTurno_CompaneroId_Estado] ON [CambiosTurno] ([CompaneroId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE INDEX [IX_CambiosTurno_OrganizacionId_Estado] ON [CambiosTurno] ([OrganizacionId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    CREATE INDEX [IX_CambiosTurno_SolicitanteId_Estado] ON [CambiosTurno] ([SolicitanteId], [Estado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209161254_CambiosTurno'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209161254_CambiosTurno', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    CREATE TABLE [Incidencias] (
        [Id] uniqueidentifier NOT NULL,
        [Fecha] date NOT NULL,
        [Tipo] nvarchar(24) NOT NULL,
        [Estado] nvarchar(16) NOT NULL,
        [ProfesionalId] uniqueidentifier NULL,
        [TurnoId] uniqueidentifier NULL,
        [Descripcion] nvarchar(500) NOT NULL,
        [RegistradaPorUsuarioId] uniqueidentifier NOT NULL,
        [FechaRegistro] datetimeoffset NOT NULL,
        [ResueltaPorUsuarioId] uniqueidentifier NULL,
        [FechaResolucion] datetimeoffset NULL,
        [Resolucion] nvarchar(500) NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Incidencias] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Incidencias_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Incidencias_Turnos_TurnoId] FOREIGN KEY ([TurnoId]) REFERENCES [Turnos] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    CREATE INDEX [IX_Incidencias_OrganizacionId_Estado_Fecha] ON [Incidencias] ([OrganizacionId], [Estado], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    CREATE INDEX [IX_Incidencias_ProfesionalId] ON [Incidencias] ([ProfesionalId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    CREATE INDEX [IX_Incidencias_RegistradaPorUsuarioId] ON [Incidencias] ([RegistradaPorUsuarioId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    CREATE INDEX [IX_Incidencias_TurnoId] ON [Incidencias] ([TurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209162034_IncidenciasYRecordatorios'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209162034_IncidenciasYRecordatorios', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [TurnosExtra] ADD [FichajeId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [TurnosExtra] ADD [MinutosDescontados] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [Centros] ADD [Latitud] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [Centros] ADD [Longitud] float NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [Centros] ADD [RadioMetros] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    CREATE TABLE [Fichajes] (
        [Id] uniqueidentifier NOT NULL,
        [AsignacionId] uniqueidentifier NULL,
        [ServicioId] uniqueidentifier NULL,
        [ProfesionalId] uniqueidentifier NOT NULL,
        [Estado] nvarchar(20) NOT NULL,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NULL,
        [EntradaLatitud] float NULL,
        [EntradaLongitud] float NULL,
        [EntradaPrecisionMetros] float NULL,
        [EntradaFueraDeZona] bit NULL,
        [SalidaLatitud] float NULL,
        [SalidaLongitud] float NULL,
        [SalidaPrecisionMetros] float NULL,
        [SalidaFueraDeZona] bit NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Fichajes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Fichajes_Asignaciones_AsignacionId] FOREIGN KEY ([AsignacionId]) REFERENCES [Asignaciones] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Fichajes_Profesionales_ProfesionalId] FOREIGN KEY ([ProfesionalId]) REFERENCES [Profesionales] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    CREATE TABLE [PausasFichaje] (
        [Id] int NOT NULL IDENTITY,
        [InicioUtc] datetimeoffset NOT NULL,
        [FinUtc] datetimeoffset NULL,
        [FichajeId] uniqueidentifier NOT NULL,
        CONSTRAINT [PK_PausasFichaje] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_PausasFichaje_Fichajes_FichajeId] FOREIGN KEY ([FichajeId]) REFERENCES [Fichajes] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_TurnosExtra_FichajeId] ON [TurnosExtra] ([FichajeId]) WHERE [FichajeId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    CREATE INDEX [IX_Fichajes_AsignacionId] ON [Fichajes] ([AsignacionId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    CREATE INDEX [IX_Fichajes_OrganizacionId_ProfesionalId_InicioUtc] ON [Fichajes] ([OrganizacionId], [ProfesionalId], [InicioUtc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Fichajes_ProfesionalId] ON [Fichajes] ([ProfesionalId]) WHERE [Estado] IN (''EnCurso'', ''EnPausa'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    CREATE INDEX [IX_PausasFichaje_FichajeId] ON [PausasFichaje] ([FichajeId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    ALTER TABLE [TurnosExtra] ADD CONSTRAINT [FK_TurnosExtra_Fichajes_FichajeId] FOREIGN KEY ([FichajeId]) REFERENCES [Fichajes] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210111647_Fichajes2'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261210111647_Fichajes2', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DELETE FROM [Notificaciones] WHERE [Tipo] = N'CuadrantePublicado';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    ALTER TABLE [Turnos] DROP CONSTRAINT [FK_Turnos_Cuadrantes_CuadranteId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [ExcepcionesRegla];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [LecturasCuadrante];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [PlantillaLineas];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [ReglasPlanificacion];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [VersionesCuadrante];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [PlantillasCuadrante];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP TABLE [Cuadrantes];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DROP INDEX [IX_Turnos_CuadranteId_TipoTurnoId_Fecha] ON [Turnos];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DECLARE @var6 nvarchar(max);
    SELECT @var6 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Turnos]') AND [c].[name] = N'CuadranteId');
    IF @var6 IS NOT NULL EXEC(N'ALTER TABLE [Turnos] DROP CONSTRAINT ' + @var6 + ';');
    ALTER TABLE [Turnos] DROP COLUMN [CuadranteId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    DECLARE @var7 nvarchar(max);
    SELECT @var7 = QUOTENAME([d].[name])
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Servicios]') AND [c].[name] = N'ConfiguracionReglas');
    IF @var7 IS NOT NULL EXEC(N'ALTER TABLE [Servicios] DROP CONSTRAINT ' + @var7 + ';');
    ALTER TABLE [Servicios] DROP COLUMN [ConfiguracionReglas];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    CREATE INDEX [IX_Turnos_ServicioId_TipoTurnoId_Fecha] ON [Turnos] ([ServicioId], [TipoTurnoId], [Fecha]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210162944_QuitarCuadrantesYReglas'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261210162944_QuitarCuadrantesYReglas', N'10.0.13');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    ALTER TABLE [Turnos] ADD [EspecialidadId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    ALTER TABLE [Turnos] ADD [PuestoId] uniqueidentifier NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    ALTER TABLE [TiposTurno] ADD [EsUrgencia] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE TABLE [Puestos] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(100) NOT NULL,
        [Tipo] nvarchar(20) NOT NULL,
        [Activo] bit NOT NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_Puestos] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Puestos_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE TABLE [LineasPlanilla] (
        [Id] uniqueidentifier NOT NULL,
        [ServicioId] uniqueidentifier NOT NULL,
        [DiaSemana] int NOT NULL,
        [TipoTurnoId] uniqueidentifier NOT NULL,
        [EspecialidadId] uniqueidentifier NULL,
        [PuestoId] uniqueidentifier NULL,
        [VersionFila] rowversion NOT NULL,
        [OrganizacionId] uniqueidentifier NULL,
        CONSTRAINT [PK_LineasPlanilla] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_LineasPlanilla_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LineasPlanilla_Puestos_PuestoId] FOREIGN KEY ([PuestoId]) REFERENCES [Puestos] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LineasPlanilla_Servicios_ServicioId] FOREIGN KEY ([ServicioId]) REFERENCES [Servicios] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LineasPlanilla_TiposTurno_TipoTurnoId] FOREIGN KEY ([TipoTurnoId]) REFERENCES [TiposTurno] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE INDEX [IX_Turnos_EspecialidadId] ON [Turnos] ([EspecialidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Turnos_PuestoId_Fecha_TipoTurnoId] ON [Turnos] ([PuestoId], [Fecha], [TipoTurnoId]) WHERE [PuestoId] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE INDEX [IX_LineasPlanilla_EspecialidadId] ON [LineasPlanilla] ([EspecialidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE INDEX [IX_LineasPlanilla_PuestoId] ON [LineasPlanilla] ([PuestoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE INDEX [IX_LineasPlanilla_ServicioId_DiaSemana] ON [LineasPlanilla] ([ServicioId], [DiaSemana]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE INDEX [IX_LineasPlanilla_TipoTurnoId] ON [LineasPlanilla] ([TipoTurnoId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Puestos_ServicioId_Nombre] ON [Puestos] ([ServicioId], [Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    ALTER TABLE [Turnos] ADD CONSTRAINT [FK_Turnos_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    ALTER TABLE [Turnos] ADD CONSTRAINT [FK_Turnos_Puestos_PuestoId] FOREIGN KEY ([PuestoId]) REFERENCES [Puestos] ([Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212123615_Planillas'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261212123615_Planillas', N'10.0.13');
END;

COMMIT;
GO

