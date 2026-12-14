# Planilla: quirófanos, consultas y urgencias

Rejilla semanal de un servicio (menú «Planilla»): días en filas, franjas (tipos de turno) en columnas y, en cada casilla, especialidad, quirófano o consulta y equipo. No guarda ningún dato de pacientes.

- **Quirófanos y consultas**: salas de cada servicio (`/api/servicios/{id}/puestos`).
- **Turno**: admite sala y especialidad (ambas opcionales). Una sala no puede tener dos turnos a la vez.
- **Urgencia**: se marca en el tipo de turno y se destaca en la planilla.
- **Semana tipo** (`/api/servicios/{id}/planilla-semanal`): lo que se repite cada semana. «Rellenar desde la semana tipo» crea los turnos de la semana visible con sus plazas; repetirlo no duplica. Cambiar la semana tipo no altera turnos ya creados.
- **Equipo**: se asigna en el detalle del turno, con las mismas comprobaciones que en el calendario.

Gestionan administrador de la sociedad y coordinador; el resto de perfiles de lectura solo consultan.
