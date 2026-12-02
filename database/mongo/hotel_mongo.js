const reiniciar = typeof process !== "undefined" && process.env.HOTEL_MONGO_REINICIAR === "1";
const bd = db.getSiblingDB("hotel_mongo");

if (reiniciar) {
  bd.resenas.drop();
  bd.mensajes.drop();
  bd.respaldos.drop();
}

const existentes = bd.getCollectionNames();

if (!existentes.includes("resenas")) {
  bd.createCollection("resenas", {
    validator: {
      $jsonSchema: {
        bsonType: "object",
        required: ["reservaId", "personaId", "huesped", "tipoHabitacion", "calificacion", "comentario", "fecha"],
        properties: {
          reservaId: { bsonType: ["int", "long", "double"], minimum: 1 },
          personaId: { bsonType: ["int", "long", "double"], minimum: 1 },
          huesped: { bsonType: "string" },
          tipoHabitacion: { bsonType: "string" },
          calificacion: { bsonType: ["int", "long", "double"], minimum: 1, maximum: 5 },
          comentario: { bsonType: "string" },
          fotos: { bsonType: "array", items: { bsonType: "string" } },
          respuestaHotel: { bsonType: ["string", "null"] },
          fecha: { bsonType: "date" }
        }
      }
    }
  });
}

if (!existentes.includes("mensajes")) {
  bd.createCollection("mensajes", {
    validator: {
      $jsonSchema: {
        bsonType: "object",
        required: ["nombre", "correo", "asunto", "mensaje", "respondido", "fecha"],
        properties: {
          nombre: { bsonType: "string" },
          correo: { bsonType: "string" },
          telefono: { bsonType: ["string", "null"] },
          asunto: { bsonType: "string" },
          mensaje: { bsonType: "string" },
          respondido: { bsonType: "bool" },
          fecha: { bsonType: "date" }
        }
      }
    }
  });
}

if (!existentes.includes("respaldos")) {
  bd.createCollection("respaldos");
}

bd.resenas.createIndex({ reservaId: 1 }, { unique: true });
bd.resenas.createIndex({ tipoHabitacion: 1 });
bd.mensajes.createIndex({ respondido: 1, fecha: -1 });
bd.respaldos.createIndex({ fecha: -1 });

if (bd.resenas.countDocuments() === 0) {
  bd.resenas.insertMany([
    {
      reservaId: 1, personaId: 3, huesped: "María Rodríguez", tipoHabitacion: "Estándar",
      calificacion: 5, comentario: "Muy limpio y el desayuno caribeño buenísimo.",  fecha: new Date("2026-09-20")
    },
    {
      reservaId: 2, personaId: 4, huesped: "José Vargas", tipoHabitacion: "Superior",
      calificacion: 4, comentario: "Buena atención, el wifi era un poco lento.",
      fecha: new Date("2026-09-30")
    },
    {
      reservaId: 3, personaId: 5, huesped: "Emily Johnson", tipoHabitacion: "Suite",
      calificacion: 5, comentario: "The ocean view was amazing!",
      respuestaHotel: "Thank you, Emily! We hope to see you again.", fecha: new Date("2026-10-12")
    }
  ]);
}

if (bd.mensajes.countDocuments() === 0) {
  bd.mensajes.insertMany([
    {
      nombre: "Sofía Rojas", correo: "sofia@correo.test", asunto: "Reserva para un grupo",
      mensaje: "¿Tienen tarifa para 10 personas en enero?", respondido: false, fecha: new Date()
    },
    {
      nombre: "Diego Araya", correo: "diego@correo.test", telefono: "8800-2222", asunto: "Mascotas",
      mensaje: "¿Aceptan perros pequeños?", respondido: true, fecha: new Date()
    }
  ]);
}

print("hotel_mongo listo -> resenas: " + bd.resenas.countDocuments() +
      ", mensajes: " + bd.mensajes.countDocuments() +
      ", respaldos: " + bd.respaldos.countDocuments());

