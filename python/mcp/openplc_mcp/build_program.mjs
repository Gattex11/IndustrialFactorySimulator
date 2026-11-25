// build_program.mjs — Compila un programa ST con STruC++ y prepara la carpeta
// "core/generated" que espera el OpenPLC Runtime v4 (/api/upload-file).
//
// Uso: node build_program.mjs <programa.st> <carpeta_salida> [--modbus-port 502]
//
// Variables de entorno opcionales:
//   STRUCPP_DIR        carpeta del paquete strucpp (por defecto ../../../tools/strucpp-0.8.0/package)
//   OPENPLC_EDITOR_RES carpeta "resources" del OpenPLC Editor (headers y librerías version-locked)

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const [, , stPath, outDir, ...rest] = process.argv;
if (!stPath || !outDir) {
  console.error("Uso: node build_program.mjs <programa.st> <carpeta_salida> [--modbus-port 502]");
  process.exit(2);
}
const portIdx = rest.indexOf("--modbus-port");
const modbusPort = portIdx >= 0 ? Number(rest[portIdx + 1]) : 502;

const strucppDir = process.env.STRUCPP_DIR || path.resolve(here, "../../../tools/strucpp-0.8.0/package");
const editorRes =
  process.env.OPENPLC_EDITOR_RES ||
  path.join(process.env.LOCALAPPDATA || "", "Programs", "OpenPLC Editor", "resources");

const strucpp = await import(pathToFileURL(path.join(strucppDir, "dist", "node", "index.js")).href);

const source = fs.readFileSync(stPath, "utf-8");
const md5 = crypto.createHash("md5").update(source).digest("hex");
const libsDir = path.join(editorRes, "strucpp", "libs");
const libraries = fs.existsSync(libsDir) ? strucpp.discoverStlibs(libsDir) : [];

const result = strucpp.compile(source, {
  headerFileName: "generated.hpp",
  fileName: path.basename(stPath),
  debug: true,
  lineMapping: true,
  libraries,
  md5,
});

if (!result.success) {
  const sm = strucpp.buildSourceMap([{ fileName: path.basename(stPath), source }]);
  for (const e of result.errors) console.error(strucpp.formatDiagnostic(e, sm));
  process.exit(1);
}

fs.rmSync(outDir, { recursive: true, force: true });
fs.mkdirSync(outDir, { recursive: true });
const write = (name, content) => fs.writeFileSync(path.join(outDir, name), content);

if (result.cppFiles && result.cppFiles.length > 0) {
  for (const f of result.cppFiles) write(f.name, f.content);
} else {
  write("generated.cpp", result.cppCode);
}
write("generated.hpp", result.headerCode);
if (result.debugTableCpp) write("generated_debug.cpp", result.debugTableCpp);
if (result.debugMap) write("debug-map.json", JSON.stringify(result.debugMap, null, 2));

// Headers del runtime STruC++ (los del Editor instalado, misma versión que el compilador)
const incSrc = path.join(editorRes, "strucpp", "runtime", "include");
const incDst = path.join(outDir, "strucpp_runtime", "include");
fs.cpSync(incSrc, incDst, { recursive: true });

// defines.h: el shim del Runtime (runtime_v4_entry.cpp) exige PROGRAM_MD5
write("defines.h", `#pragma once\n#define PROGRAM_MD5 "${md5}"\n`);

// Plugin Modbus TCP esclavo: el Runtime activa el plugin cuyo nombre coincide
// con el del archivo en conf/ (modbus_slave.json -> plugin "modbus_slave")
fs.mkdirSync(path.join(outDir, "conf"), { recursive: true });
write(
  path.join("conf", "modbus_slave.json"),
  JSON.stringify(
    {
      network_configuration: { host: "0.0.0.0", port: modbusPort },
      // Mapa fijo (compatible v3): HR 0-1023 = %QW, HR 1024-2047 = %MW
      buffer_mapping: {
        holding_registers: { qw_count: 1024, mw_count: 1024, md_count: 0, ml_count: 0 },
        coils: { qx_bits: 8192, mx_bits: 0 },
        discrete_inputs: { ix_bits: 8192 },
        input_registers: { iw_count: 1024 },
      },
    },
    null,
    2,
  ),
);

// image.conf: reserva el tamaño completo de cada tabla para que el mapa Modbus
// no se encoja ni se desplace según las variables que use cada programa.
write(
  "image.conf",
  [
    "format_version=2",
    "bool_input=8192 bits",
    "bool_output=8192 bits",
    "int_input=1024 words",
    "int_output=1024 words",
    "int_memory=1024 words",
    "",
  ].join("\n"),
);

for (const w of result.warnings || []) console.error("AVISO:", w.message);
console.log(JSON.stringify({ ok: true, md5, outDir, files: fs.readdirSync(outDir) }));
