# Política de privacidad y uso de datos — GrowthMD

**Última actualización:** 6 de diciembre de 2026  
**Versión web pública (GitHub Pages):** https://denniac.github.io/growthmd/privacy/

---

## 1. Responsable del tratamiento y contacto

- **Responsable:** Denilson Anachury (persona natural)
- **Aplicación:** GrowthMD
- **Correo de contacto:** denilson.anachury@gmail.com

## 2. Público objetivo y alcance

GrowthMD está dirigida exclusivamente a **profesionales de la salud (usuarios adultos)** como herramienta de apoyo para calcular percentiles y puntuaciones Z de crecimiento infantil según los estándares de la Organización Mundial de la Salud (OMS, 0 a 60 meses).

La aplicación **no está dirigida a niños, niñas ni adolescentes** y no requiere creación de cuentas para padres, cuidadores ni pacientes.

## 3. Datos que procesa la aplicación y minimización

En su operación actual offline, el profesional puede registrar en su propio dispositivo:

- **Datos del paciente pediátrico:** nombre, fecha de nacimiento, sexo, fecha de medición, postura de medición y medidas antropométricas (peso, longitud/estatura, perímetro cefálico, perímetro brazal y pliegues cutáneos opcionales), junto con los percentiles y puntuaciones Z calculados.
- **Perfil local del profesional (opcional):** nombre, subtítulo o especialidad y foto de perfil almacenada localmente.

**Sin documentos oficiales de identidad:** GrowthMD no solicita ni almacena NUIP, registro civil ni ningún otro número oficial de identificación de los menores.

**Cero analíticas ni publicidad:** la aplicación no recopila telemetría, rastreadores de terceros, SDKs publicitarios ni identificadores de seguimiento.

## 4. Almacenamiento 100% local (sin servidores)

Toda la información registrada en GrowthMD se guarda **únicamente de forma local en el dispositivo del profesional** (almacenamiento privado de la aplicación). En la versión actual no existen cuentas en la nube, sincronización remota ni servidores que reciban o almacenen los datos de los pacientes o del profesional.

## 5. Compartición de resultados (PDF y código QR)

Cuando el profesional decide compartir un resultado con los padres o cuidadores:

- **Reporte PDF de solo lectura:** se genera directamente en el dispositivo sin conexión y solo sale del equipo si el profesional lo comparte mediante las opciones del sistema operativo.
- **Código QR y visor web (`https://denniac.github.io/growthmd/`):** toda la información clínica del resumen viaja codificada en el fragmento de la URL (`#z1....`) y se decodifica localmente en el navegador. Los navegadores no envían el fragmento `#` al servidor web, por lo que ningún servidor recibe los datos del reporte.

**Advertencia importante sobre enlaces QR:** el enlace codificado en el QR no está cifrado; cualquier persona con acceso a la imagen del código QR o a la URL completa podrá visualizar su contenido. Comparte los reportes únicamente con padres, madres o acudientes autorizados.

## 6. Permisos del dispositivo

GrowthMD solicita acceso a la **cámara** o a la **galería de fotos** únicamente cuando el profesional elige de manera voluntaria añadir o actualizar la fotografía de su perfil local. La foto permanece guardada en el almacenamiento privado de la aplicación.

## 7. Protección de datos de menores y derechos del titular (Ley 1581 de 2012)

Conforme al régimen colombiano de protección de datos personales (Ley 1581 de 2012 y Decreto 1377 de 2013), los datos de salud y de niños, niñas y adolescentes tienen protección especial:

- Dado que los datos permanecen bajo el control exclusivo del dispositivo del profesional, el profesional de salud o institución actúa como **Responsable del Tratamiento** frente al paciente y sus acudientes, y debe obtener la autorización previa, expresa e informada de los padres o representantes legales antes de registrar la información.
- El profesional es responsable de mantener medidas básicas de seguridad sobre su dispositivo (bloqueo de pantalla, cifrado del sistema y control de copias de seguridad del equipo).
- **Eliminación de datos:** al no existir base de datos centralizada, toda la información almacenada en el equipo se elimina de forma definitiva borrando los datos de la aplicación en los ajustes del sistema operativo o desinstalando GrowthMD.

## 8. Descargo clínico y atribución OMS

GrowthMD es una herramienta de apoyo al cálculo antropométrico basada en los Patrones de Crecimiento Infantil de la Organización Mundial de la Salud (Ginebra, 2006) y criterios clínicos de la Resolución 2465.

**No constituye una historia clínica oficial** ni sustituye el criterio médico profesional ni las obligaciones legales de custodia de historia clínica. GrowthMD es un proyecto independiente y no está afiliado ni certificado por la OMS.

## 9. Cambios a esta política y consultas

Si en futuras versiones se incorporan servicios en la nube (como copias de seguridad o sincronización entre dispositivos), esta política será actualizada antes de habilitar dichas funciones.

Para cualquier consulta, solicitud o comentario sobre privacidad, escribe a `denilson.anachury@gmail.com`.
