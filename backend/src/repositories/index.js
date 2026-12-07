const { createRepository } = require('./baseRepository');

const titleRepository = createRepository({
  table: 'titles',
  fields: {
    name: 'name',
    type: 'type',
    genre: 'genre',
    mood: 'mood',
    durationMin: 'duration_min',
    totalEpisodes: 'total_episodes',
    watchedEpisodes: 'watched_episodes',
    status: 'status',
    rating: 'rating',
    review: 'review',
  },
});

const partyRepository = createRepository({
  table: 'watch_parties',
  fields: {
    name: 'name',
    partyDate: 'party_date',
    location: 'location',
    notes: 'notes',
    guests: 'guests',
    titleIds: 'title_ids',
    status: 'status',
  },
  jsonFields: ['guests', 'titleIds'],
});

module.exports = { titleRepository, partyRepository };
