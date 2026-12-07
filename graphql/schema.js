/**
 * GraphQL (POST /graphql). Memakai lapisan service & validasi yang SAMA dengan REST.
 * Keamanan: API key diperiksa di server.js untuk semua request; mutation wajib login + role.
 *   - createParticipant / updateParticipant : admin, editor
 *   - deleteParticipant                      : admin saja
 */
const {
  GraphQLSchema, GraphQLObjectType, GraphQLString, GraphQLInt, GraphQLFloat, GraphQLBoolean,
  GraphQLID, GraphQLNonNull, GraphQLList, GraphQLError
} = require('graphql');
const svc = require('../services/eventService');
const auth = require('../services/authService');
const { keV2, pesertaV2 } = require('../services/serializers');
const storage = require('../services/storageService');

// Ubah error terkontrol (statusCode) menjadi GraphQLError yang membawa kode HTTP-nya
function bungkus(fn) {
  return (...args) => {
    try {
      return fn(...args);
    } catch (err) {
      if (err.statusCode) {
        throw new GraphQLError(err.message, { extensions: { statusCode: err.statusCode } });
      }
      throw err;
    }
  };
}

const NN = (t) => new GraphQLNonNull(t);

const Address = new GraphQLObjectType({
  name: 'Address',
  fields: {
    available: { type: NN(GraphQLBoolean) },
    reason: { type: GraphQLString },
    displayName: { type: GraphQLString },
    city: { type: GraphQLString },
    state: { type: GraphQLString },
    country: { type: GraphQLString },
    source: { type: GraphQLString }
  }
});

const Location = new GraphQLObjectType({
  name: 'Location',
  fields: {
    name: { type: NN(GraphQLString) },
    latitude: { type: NN(GraphQLFloat) },
    longitude: { type: NN(GraphQLFloat) },
    address: { type: Address }
  }
});

const Safety = new GraphQLObjectType({
  name: 'Safety',
  fields: { level: { type: GraphQLString }, status: { type: GraphQLString }, recommendation: { type: GraphQLString } }
});

const Weather = new GraphQLObjectType({
  name: 'Weather',
  fields: {
    available: { type: NN(GraphQLBoolean) },
    reason: { type: GraphQLString },
    temperatureC: { type: GraphQLFloat },
    windSpeedKmh: { type: GraphQLFloat },
    condition: { type: GraphQLString },
    safety: { type: Safety }
  }
});

const Participant = new GraphQLObjectType({
  name: 'Participant',
  fields: () => ({
    id: { type: NN(GraphQLID) },
    eventId: { type: NN(GraphQLID) },
    name: { type: NN(GraphQLString) },
    email: { type: NN(GraphQLString) },
    createdAt: { type: GraphQLString },
    // RELASI: peserta -> event
    event: { type: Event, resolve: bungkus((p) => keV2(svc.ambilEvent(p.eventId))) }
  })
});

const Event = new GraphQLObjectType({
  name: 'Event',
  fields: () => ({
    id: { type: NN(GraphQLID) },
    name: { type: NN(GraphQLString) },
    date: { type: NN(GraphQLString) },
    location: { type: NN(Location) },
    weather: { type: NN(Weather) },
    participantCount: { type: NN(GraphQLInt) },
    createdAt: { type: GraphQLString },
    // RELASI: event -> peserta
    participants: {
      type: NN(new GraphQLList(NN(Participant))),
      resolve: (e) => storage.getParticipantsByEvent(e.id).map(pesertaV2)
    }
  })
});

const Query = new GraphQLObjectType({
  name: 'Query',
  fields: {
    // Query 1 (tanpa argumen)
    events: {
      type: NN(new GraphQLList(NN(Event))),
      resolve: bungkus(() => svc.daftarEvent().map((e) => keV2(e)))
    },
    // Query 2 (dengan argumen)
    event: {
      type: Event,
      args: { id: { type: NN(GraphQLID) } },
      resolve: bungkus((_, { id }) => keV2(svc.ambilEvent(id)))
    },
    // Query 3 (argumen opsional) - data resource kedua
    participants: {
      type: NN(new GraphQLList(NN(Participant))),
      args: { eventId: { type: GraphQLID } },
      resolve: bungkus((_, { eventId }) => svc.daftarPeserta(eventId).map(pesertaV2))
    }
  }
});

const Mutation = new GraphQLObjectType({
  name: 'Mutation',
  fields: {
    createParticipant: {
      type: NN(Participant),
      args: {
        eventId: { type: NN(GraphQLID) },
        name: { type: NN(GraphQLString) },
        email: { type: NN(GraphQLString) }
      },
      resolve: bungkus((_, args, ctx) => {
        auth.wajibRole(ctx.pengguna(), ['admin', 'editor']);
        return pesertaV2(svc.buatPeserta(args));
      })
    },
    updateParticipant: {
      type: NN(Participant),
      args: { id: { type: NN(GraphQLID) }, name: { type: GraphQLString }, email: { type: GraphQLString } },
      resolve: bungkus((_, { id, ...data }, ctx) => {
        auth.wajibRole(ctx.pengguna(), ['admin', 'editor']);
        return pesertaV2(svc.ubahPeserta(id, data));
      })
    },
    deleteParticipant: {
      type: NN(GraphQLBoolean),
      args: { id: { type: NN(GraphQLID) } },
      resolve: bungkus((_, { id }, ctx) => {
        auth.wajibRole(ctx.pengguna(), ['admin']);
        svc.hapusPeserta(id);
        return true;
      })
    }
  }
});

module.exports = new GraphQLSchema({ query: Query, mutation: Mutation });
