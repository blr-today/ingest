-- Description: This script is executed before the build of the database
-- json_replace is a no-op on missing keys, so give every event a keywords array
UPDATE events SET event_json = json_set(event_json, '$.keywords', json('[]'))
WHERE json_type(event_json, '$.keywords') IS NULL;

-- Small World runs mass-produced workshops and socials
-- See 1/2 star rated reviews of their workshop at https://maps.app.goo.gl/UykxKFSYSgsEU6qCA
-- Brik Oven outlets now host them, listed on district as Tarayana Ventures
-- e.g. https://www.district.in/events/clay-miniature-world-jun12-2026-buy-tickets
DELETE FROM events
WHERE
  event_json ->> '$.location.name' LIKE '%small world%'
  OR event_json ->> '$.name' LIKE '%small world%'
  OR event_json ->> '$.keywords' LIKE '%small world%'
  OR event_json ->> '$.organizer.name' LIKE '%small world%'
  OR event_json ->> '$.organizer.name' LIKE '%flatworld ventures%'
  OR event_json ->> '$.organizer.name' LIKE '%tarayana ventures%'
  OR event_json ->> '$.location.name' LIKE '%brik oven%';

-- Urban Solace is a good venue, but their events are all food discounts essentially.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  -- Gilly Super Bar in St Mark's Road is hosting mostly DJ nights
  -- and Small World events.
  ( 
    event_json ->> '$.location.name' LIKE '%gilly%'
    AND event_json ->> '$.location' LIKE '%super bar%'
    AND event_json ->> '$.location' LIKE '%st mark%'
  )
  OR event_json ->> '$.organizer.name' LIKE '%urban solace%'
  -- Small World socials, which BMS names only on the banner
  OR event_json ->> '$.organizer.name' LIKE '%small world%'
  OR event_json ->> '$.description' GLOB '*Small World*'
  OR url = 'https://in.bookmyshow.com/events/couple-dance-workshop/ET00417785'
  
  -- If you're paying someone to listen, please find a counseller
  -- I consider these scam events.
  OR lower(event_json ->> '$.name') LIKE 'openup with %'
  OR lower(event_json ->> '$.name') LIKE '%gift of listening%'
  OR lower(event_json ->> '$.name') LIKE '%art of listening%'
  OR lower(event_json ->> '$.name') LIKE '%listening table%'
  OR lower(event_json ->> '$.name') LIKE '%hug therapy%'

  -- These look like Small World events at Social venues
  -- But even if they aren't, the reviews are very bad.
  -- And sound exactly like the Small world reviews
  OR event_json ->> '$.organizer.name' LIKE '%growth sailor%'
  -- Same mass-produced art dates and socials, 241 listings at a time
  OR event_json ->> '$.organizer.name' LIKE '%social sailor%'
  -- Silly dating events: https://district.in/free-speed-dating-events-in-bengaluru-sep7-2024/event
  OR event_json ->> '$.organizer.name' LIKE '%your dream partner%'
  -- Silly dating events on district
  OR event_json ->> '$.organizer.name' LIKE '%vinit kotadiya%'
  -- It is a cool well-reviewed venue in Jayanagar
  -- But you can drop by any day and do almost any workshop anyway.
  -- https://maps.app.goo.gl/8LBm3zjMRM3VS71E8
  -- https://highape.com/bangalore?search=Know+How
  OR event_json ->> '$.organizer.name' LIKE '%Know How%'
  -- Disha is the organizer at Know How.
  OR event_json ->> '$.organizer.name' LIKE '%Disha Gangadhar%'
  -- Also art events of unknown quality but there's a lot of them.
  OR event_json ->> '$.organizer.name' LIKE '%ANSHUL SUNDER SHARMA%'
  -- Same: Lots of art events always happening
  OR event_json ->> '$.organizer.name' LIKE '%STORYZONE%'
  OR event_json ->> '$.organizer.name' LIKE '%ZIEL RIFLE SOCIETY%'
  
  -- Silly dating event organizer: https://district.in/search?q=Rashid%20Mubarak%20Nadaf
  OR event_json ->> '$.organizer.name' LIKE '%rashid mubarak nadaf%';


-- https://www.district.in/events/parsec-jayanagar-by-param-2025-buy-tickets
-- These are regular museum tickets, not special events
DELETE FROM events
WHERE
  lower(event_json ->> '$.organizer.name') = 'param foundation'
  OR event_json ->> '$.name' LIKE 'parsec%';


DELETE FROM events
WHERE
  url IN (
    'https://together.buzz/event/test-ghofp8gg' -- Test event
    -- Music Camp is a very long event.
,
    'https://attagalatta.com/event_page.php?eventid=EVT1078'
-- The last date to apply is gone (25 May)
,   'https://map-india.org/map-events/training-course-in-conservation-of-photographs-in-museums-archives-and-collections/'
    -- Two-month course, not an event
,   'https://map-india.org/map-events/training-programme-in-principles-of-conservation-of-photographic-materials-building-practical-skills-to-preserve-photographic-heritage/'
    -- Multi-outlet bar promotion, not an event
,   'https://puttingscene.com/events/J8GZJF'
    -- AllEvents-only concert with no organiser or price
,   'https://allevents.in/bangalore/dhvani-bhanushali-live-in-bengaluru/3900030555036325'
    -- Board Games Eve (ET00510343) lists every session of these
,   'https://in.bookmyshow.com/activities/board-game-night/ET00467180'
,   'https://in.bookmyshow.com/activities/board-games-night/ET00482309'
  );

-- An AllEvents test account that lists family get-togethers
DELETE FROM events
WHERE event_json ->> '$.organizer.name' = '1234556789';

-- Season tickets and memberships are not events
-- e.g. https://www.district.in/events/isl-2026-27-bengaluru-fc-membership-pass-buy-tickets
DELETE FROM events
WHERE
  lower(event_json ->> '$.name') LIKE '%membership%'
  OR lower(event_json ->> '$.name') LIKE '%season pass%'
  OR lower(event_json ->> '$.name') LIKE '%season ticket%';


-- Low Quality events, and trips/treks from OdysseyVibes.in
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  event_json ->> '$.organizer.name' LIKE 'Odyssey vibes'
  -- BMS drops organizers, but names Odyssey Vibes as the venue
  OR event_json ->> '$.location.name' LIKE 'Odyssey vibes%'
  -- https://urbanaut.app/about-hightable
  -- Currently rated 2.7 at Urbanaut
  -- Mostly stranger meets which are anyway meh.
  OR event_json ->> '$.organizer.name' LIKE 'HighTable'
  -- Stranger food meets rated 2.8
  OR event_json ->> '$.organizer.name' LIKE 'Bento Bento'
  -- Singles Mixers
  OR event_json ->> '$.organizer.name' LIKE 'Lobster Search'
  -- Low-quality Bangalore events or trips to outside BLR
  -- https://urbanaut.app/about-travel-trip-tourist
  OR event_json ->> '$.organizer.name' LIKE 'Travel Trip Tourist'
  -- Coworking is not events, but Sofar names secret venues by type
  OR (
    event_json ->> 'name' LIKE '%Co-Working%'
    AND url NOT LIKE 'https://www.sofarsounds.com/%'
  )
  -- Advertisement for Rage Room Indiranagar
  OR url LIKE '%rage-room%'
  -- Social Mixers category on district
  OR (
    url like '%district.in%'
    and event_json  ->> '$.keywords' LIKE '%Social Mixers%'
  );


-- Mark some events as not happening in Bangalore
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'NOTINBLR')
  )
  -- Trips that technically start at KIAL airport
WHERE
  (
    event_json ->> '$.organizer.name' LIKE 'Sheena - Banjara%'
    OR event_json ->> '$.description' LIKE '%Karnataka Trekkers%'
    -- https://together.buzz/host/j-n-tulika-hdj, Yoga Retreats
    OR event_json ->> '$.performer.name' LIKE '%J N TULIKA%'
    OR url LIKE '%weekend-getaway%'
  ) OR (
    url like '%district.in%' AND 
      (
        event_json->>'$.keywords' LIKE '%camping%'
        OR event_json->>'$.keywords' LIKE '%trip%'
      )
  );


-- You cant attend a BIC Podcast
DELETE FROM events
WHERE
  event_json ->> '$.keywords' LIKE '%BIC%'
  AND event_json ->> '$.keywords' LIKE '%podcast%';


-- Woo-Woo https://rationalwiki.org/wiki/Woo
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'WOOWOO')
  )
WHERE
  (
    event_json ->> '$.name' LIKE '%QI Gong%'
    OR event_json ->> '$.name' LIKE '%tarot %'
    OR event_json ->> '$.name' LIKE '%Sound Immersion%'
    OR event_json ->> '$.name' LIKE '%sound bath%'
    OR event_json ->> '$.url'  LIKE '%sound-bath%'
    OR event_json ->> '$.name' LIKE '%sound healing%'
    OR event_json ->> '$.description' LIKE '%sound healing%'
    OR event_json ->> '$.description' LIKE '%pranic heal%'
    OR event_json ->> '$.description' LIKE '%aurabliss%'
    OR event_json ->> '$.name' LIKE '%Breathwork%'
    OR event_json ->> '$.name' LIKE '%SoundBath%'
    OR event_json ->> '$.name' LIKE '%ayurvedic workshop%'
    -- By tapping into your true voice, you have the ability to shift your reality
    OR event_json ->> '$.name' LIKE '%voice activation%'
    -- https://urbanaut.app/spot/akashic-records-workshop-june2025
    -- Messages from your guides and galactic family
    -- Insights into your soul’s themes, patterns, and past/future timelines
    -- Energetic healing and alignment as guided
    OR event_json ->> '$.organizer.name' LIKE '%sumedha purohit%'
    OR event_json ->> '$.description' LIKE '%cosmicsoulwhisperer%'
    -- Zuva Life
    OR event_json ->> '$.description' LIKE '%soul-led session%'
    -- https://urbanaut.app/partner/tarotwithtan
    OR event_json ->> '$.organizer.name' LIKE '%tarot with tan%'
    -- https://allevents.in/org/channel-ur-life-wellness-clinic/23383426
    OR event_json ->> '$.organizer.name' LIKE '%channel ur life%'
    -- They claim to treat Autism, Past Life Trauma, and much more. Ms. Rashmi
    -- Aiyappa perceives time and space very differently from that of a
    -- common man. She is a creator of a space that has an answer beyond
    -- religion, belief, faith, logic and philosophy – it is an experience .
    -- It is a science that the world has been waiting for. 
    -- Aashwasan is the only organization in the world
    -- that uses spiritual science tools and techniques
    -- such as Aura science and ESP to transform lives.
    OR event_json ->> '$.organizer.name' LIKE '%aashwasan foundation%'
    -- https://urbanaut.app/spot/soul-meridian
    OR event_json ->> '$.description' LIKE '%qi gong%'
    OR event_json ->> '$.description' LIKE '%crystal healing%'
    OR event_json ->> '$.name' LIKE '%soul meridian%'
    -- Not exactly woowoo, but I don't want to promote religious events either.
    OR event_json ->> '$.name' LIKE '%iskcon%'
    -- NOt exactly woowoo
    OR event_json ->> '$.organizer.name' LIKE '%ysmen international%'
    -- Breathwork, ice baths and "reset rituals"
    OR event_json ->> '$.organizer.name' LIKE '%soundsutraa%'
    OR event_json ->> '$.name' LIKE '%family constellation%'
    OR event_json ->> '$.name' LIKE '%nervous system%'
    OR event_json ->> '$.name' LIKE '%sound alchemy%'
    OR event_json ->> '$.description' LIKE '%nervous system regulation%'
    -- https://urbanaut.app/about-healclinicin: "9 Devi energies" healing days
    OR event_json ->> '$.organizer.name' LIKE '%healclinic%'
    OR event_json ->> '$.organizer.url' LIKE '%/partner/healclinicin%'
  );


-- Religious bhajan sessions
DELETE FROM events
WHERE
  event_json ->> '$.name' LIKE '%bhajan%';


-- The Audacious Movement - WOOWOO
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'WOOWOO')
  )
WHERE
  lower(event_json ->> '$.organizer.name') IN (
    -- Very unclear what the events are about, except for "energy"
    'the audacious movement',
    -- New Acropolis is a cult ()
    'new acropolis'
  );


-- TODO: Mark high valued events
-- SELECT url, json_each.value->>'$.price' as price
-- 	FROM events, json_each(event_json->'$.offers')
-- 	WHERE CAST(json_each.value->>'$.price' AS INTEGER) >= 999;
-- Now Boarding Cafe is a boardgame venue
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'GAMES/BOARDGAMES')
  )
WHERE
  event_json ->> '$.location.name' LIKE 'Now Boarding Cafe%';


-- All ReRoll hosted events, irrespective of venue
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'GAMES/BOARDGAMES')
  )
WHERE
  url LIKE '%with-reroll%';


-- Mark treks and camping as NOTINBLR
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'NOTINBLR')
  )
WHERE
  (
    url LIKE '%-trek%'
    OR url LIKE '%camping%'
  )
  -- Sometimes called My Hikes India
  OR event_json ->> '$.organizer.name' LIKE 'my hikes%'
  OR event_json ->> '$.organizer.name' LIKE 'around big cities'
  OR event_json ->> '$.organizer.name' LIKE 'banbanjara travels llp'
  OR event_json ->> '$.organizer.name' LIKE 'dev balaji'
  -- Wonderla Amusement Park
  OR event_json ->> '$.organizer.name' LIKE '%wonderla%'
  -- Jollywood Adventure Park tickets
  OR event_json ->> '$.organizer.name' LIKE '%vels studios and entertainment%'
  -- Indiranagar Mini Golf Arena advertisements
  OR event_json ->> '$.organizer.name' LIKE 'mini golf madness llp'
  OR event_json ->> '$.organizer.name' LIKE '%escape2explore%'
  OR event_json ->> '$.organizer.name' LIKE '%escape 2 explore%'
  OR event_json ->> '$.organizer.name' LIKE 'highwaymen moto-biking group'
  OR event_json ->> '$.organizer.name' LIKE 'tiri tara'
  OR event_json ->> '$.organizer.name' LIKE 'namma trip'
  OR event_json ->> '$.organizer.name' LIKE '%tripper trails%'
  OR event_json ->> '$.organizer.name' LIKE '%tripbae%'
  OR event_json ->> '$.organizer.name' LIKE '%bolantur prabhu keerthan%'
  -- Around Big Cities treks list the organizer as a person
  OR event_json ->> '$.organizer.name' LIKE 'ameeshi goenka'
  OR event_json ->> '$.location.name' LIKE 'around big cities'
  OR event_json ->> '$.organizer.name' LIKE '%wanderon%'
  OR event_json ->> '$.organizer.name' LIKE 'thegreatbeyond.in'
  OR event_json ->> '$.name' LIKE '%trek%'
  OR event_json ->> '$.name' LIKE '%tour package%'
  OR event_json ->> '$.name' LIKE '%trip to %'
  OR event_json ->> '$.name' LIKE '% day trip%'
  OR event_json ->> '$.name' LIKE '%ride to %'
  OR event_json ->> '$.name' LIKE '%astro camp%'
  -- Multi-day trip packages that list a city pickup point as the venue
  OR event_json ->> '$.description' LIKE '%package amount%'
  OR event_json ->> '$.description' LIKE '%nights/days%'
  -- Wellness retreat on the outskirts
  OR event_json ->> '$.location.name' LIKE '%kshemavana%'

  -- All Travel events listed on HighApe
  OR (
    (
      event_json ->> '$.keywords' LIKE '%"travel"%'
      OR event_json ->> '$.keywords' LIKE '%"camping"%'
    )
    AND event_json ->> '$.keywords' LIKE '%"HIGHAPE"%'
  );


-- Free HIGHAPE club nights and brunches are pub promotions
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  event_json ->> '$.keywords' LIKE '%"HIGHAPE"%'
  AND event_json ->> '$.keywords' LIKE '%"FREE"%'
  AND (
    event_json ->> '$.description' LIKE '%DJ %'
    OR event_json ->> '$.description' LIKE '%on the decks%'
    OR event_json ->> '$.description' LIKE '%dance floor%'
    OR event_json ->> '$.description' LIKE '%club night%'
    OR event_json ->> '$.description' LIKE '%party night%'
    OR event_json ->> '$.description' LIKE '%for ladies%'
    OR event_json ->> '$.name' LIKE '%brunch%'
  );

UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
-- Theme/Water/Snow parks
  url like '%district.in%' AND 
  (
    event_json->>'$.keywords' LIKE '%theme park%'
    OR event_json->>'$.keywords' LIKE '%snow park%'
    OR event_json->>'$.keywords' LIKE '%water park%'
    OR event_json->>'$.keywords' LIKE '%water park%'
    OR event_json->>'$.keywords' LIKE '%Game Zones%'
    OR event_json->>'$.keywords' LIKE '%Go Karting%'
    OR event_json->>'$.keywords' LIKE '%Arcades%'
    OR event_json->>'$.name' LIKE '%Agamer Game zone%'
    OR event_json->>'$.keywords' LIKE '%Escape Room%'
    OR event_json->>'$.keywords' LIKE '%Trampoline Parks%'
    OR event_json->>'$.keywords' LIKE '%Shooting Range%'
  );


-- Workshops priced as a pass plus a fee at the venue are craft vendors like Small World
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  url LIKE 'https://in.bookmyshow.com/%'
  AND event_json ->> '$."@type"' = 'EducationEvent'
  AND replace(upper(event_json -> '$.offers'), ' ', '') LIKE '%PAYAT%VENUE%';

-- Craft outlets list their whole menu on BMS as workshops in one slot
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  url LIKE 'https://in.bookmyshow.com/%'
  AND event_json ->> '$."@type"' = 'EducationEvent'
  AND (
    SELECT count(*) FROM events other
    WHERE other.url LIKE 'https://in.bookmyshow.com/%'
      AND other.event_json ->> '$."@type"' = 'EducationEvent'
      AND other.event_json ->> '$.location.name' = events.event_json ->> '$.location.name'
      AND other.event_json ->> '$.startDate' = events.event_json ->> '$.startDate'
  ) >= 3;

-- District's activity categories are gone since the discovery API rewrite,
-- so match permanent attraction listings (play zones, karting, shooting) by name.
-- Trade expos, education fairs and jewellery shows are sales events.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  (url LIKE '%district.in%' OR url LIKE '%highape.com%' OR url LIKE '%allevents.in%' OR url LIKE '%in.bookmyshow.com%')
  AND (
    event_json ->> '$.name' LIKE '%play area%'
    OR event_json ->> '$.name' LIKE '%awesome place%'
    OR event_json ->> '$.name' LIKE 'tem: experience%'
    OR event_json ->> '$.name' LIKE '%play and party%'
    OR event_json ->> '$.name' LIKE '%loco bear%'
    OR event_json ->> '$.name' LIKE 'timezone %'
    OR event_json ->> '$.name' LIKE '%wine tour%'
    OR event_json ->> '$.name' LIKE '%play zone%'
    OR event_json ->> '$.name' LIKE '%play arena%'
    OR event_json ->> '$.name' LIKE '%play park%'
    OR event_json ->> '$.name' LIKE '%playzone%'
    OR event_json ->> '$.name' LIKE '%softplay%'
    OR event_json ->> '$.name' LIKE '%kids play%'
    OR event_json ->> '$.name' LIKE '%gaming zone%'
    OR event_json ->> '$.name' LIKE '%game zone%'
    OR event_json ->> '$.name' LIKE '%gaming arena%'
    OR event_json ->> '$.name' LIKE '%amusement park%'
    OR event_json ->> '$.name' LIKE '%fun world%'
    OR event_json ->> '$.name' LIKE '%funtura%'
    OR event_json ->> '$.name' LIKE '%timezone |%'
    OR event_json ->> '$.name' LIKE '%go-karting%'
    OR event_json ->> '$.name' LIKE '%gokarting%'
    OR event_json ->> '$.name' LIKE '%go karting%'
    OR event_json ->> '$.name' LIKE '%kartopia%'
    OR event_json ->> '$.name' LIKE '%international circuit%'
    OR event_json ->> '$.name' LIKE '%paintball%'
    OR event_json ->> '$.name' LIKE '%laser tag%'
    OR event_json ->> '$.name' LIKE '%jus jumpin%'
    OR event_json ->> '$.name' LIKE '%bounce inc%'
    OR event_json ->> '$.name' LIKE '%trampoline%'
    OR event_json ->> '$.name' LIKE '%go bowl%'
    OR event_json ->> '$.name' LIKE '%bowling bash%'
    OR event_json ->> '$.name' LIKE '%shooting club%'
    OR event_json ->> '$.name' LIKE '%shooting academy%'
    OR event_json ->> '$.name' LIKE '%equestrian%'
    OR event_json ->> '$.name' LIKE '%horse rid%'
    OR event_json ->> '$.name' LIKE '%smash room%'
    OR event_json ->> '$.name' LIKE '%mini golf%'
    OR event_json ->> '$.name' LIKE '%scary house%'
    OR event_json ->> '$.name' LIKE '%water sports%'
    OR event_json ->> '$.name' LIKE '%adventure retreat%'
    OR event_json ->> '$.name' LIKE '%rc racing%'
    OR event_json ->> '$.name' LIKE '%rc racer%'
    OR event_json ->> '$.name' LIKE '%sports academy%'
    OR event_json ->> '$.name' LIKE '%escape room%'
    OR event_json ->> '$.name' LIKE '%inflatable park%'
    OR event_json ->> '$.name' LIKE '%play house & cafe%'
    OR event_json ->> '$.name' LIKE '%kydz%'
    OR event_json ->> '$.name' LIKE '%kiddos%'
    OR event_json ->> '$.name' LIKE '%ki zone%'
    OR event_json ->> '$.name' LIKE '%rumble tumble%'
    OR event_json ->> '$.name' LIKE '%little starz%'
    OR event_json ->> '$.name' LIKE '%loco lane%'
    OR event_json ->> '$.name' LIKE '%dirty drivez%'
    OR event_json ->> '$.name' LIKE '%area 83%'
    OR event_json ->> '$.name' LIKE '%grid | bengaluru%'
    OR event_json ->> '$.name' LIKE '%lucid arena%'
    OR event_json ->> '$.name' LIKE '%mountain bear retreat%'
    OR event_json ->> '$.name' LIKE '%stallions valley%'
    OR event_json ->> '$.name' LIKE '%play time%'
    OR event_json ->> '$.name' LIKE '%play ''n'' learn%'
    OR event_json ->> '$.name' LIKE '%play o''clock%'
    OR event_json ->> '$.name' LIKE '%rc club%'
    OR event_json ->> '$.name' LIKE '%gamingalaxy%'
    OR event_json ->> '$.name' LIKE '%mysteries and lasers%'
    OR event_json ->> '$.name' LIKE '%fun time carnival%'
    OR event_json ->> '$.name' LIKE '%festival of sound and speed%'
    OR event_json ->> '$.name' LIKE '%witness the ultimate race legend%'
    OR event_json ->> '$.name' LIKE '%shin gama%'
    OR event_json ->> '$.name' LIKE '%expo%'
    OR event_json ->> '$.name' LIKE '%education fair%'
    OR event_json ->> '$.name' LIKE '%universities fair%'
    OR event_json ->> '$.name' LIKE '%university fair%'
    OR event_json ->> '$.name' LIKE '%property showcase%'
    OR event_json ->> '$.name' LIKE '%jewels show%'
    OR event_json ->> '$.name' LIKE '%silver show%'
    OR event_json ->> '$.name' LIKE '%jewellery festival%'
    OR event_json ->> '$.name' LIKE '%acetech%'
    OR event_json ->> '$.name' LIKE '%business school festival%'
    -- Operators who list the same attraction or fair under many names
    OR event_json ->> '$.organizer.name' LIKE 'career gyan'
    OR event_json ->> '$.organizer.name' LIKE 'asia jewels show'
    OR event_json ->> '$.organizer.name' LIKE 'timezone entertainment%'
    OR event_json ->> '$.organizer.name' LIKE 'ravitej kommana%'
    OR event_json ->> '$.organizer.name' LIKE 'play arena%'
    OR event_json ->> '$.organizer.name' LIKE 'intoaec'
    OR event_json ->> '$.organizer.name' LIKE 'seed global education'
    OR event_json ->> '$.organizer.name' LIKE 'jinka venu kishore%'
    OR event_json ->> '$.organizer.name' LIKE 'lci group'
    OR event_json ->> '$.organizer.name' LIKE 'liucheng international'
    OR event_json ->> '$.organizer.name' LIKE 'trade fairs'
    OR event_json ->> '$.organizer.name' LIKE 'freakout gaming zone'
    OR event_json ->> '$.organizer.name' LIKE 'golden ace shooting academy'
    OR event_json ->> '$.organizer.name' LIKE 'xball india%'
    OR event_json ->> '$.organizer.name' LIKE 'hatim noori'
    OR event_json ->> '$.organizer.name' LIKE 'stallions valley%'
    OR event_json ->> '$.organizer.name' LIKE 'brad realty%'
    OR event_json ->> '$.organizer.name' LIKE 'chintan arun desai%'
    OR event_json ->> '$.organizer.name' LIKE 'shin beyblade kommunity'
    OR event_json ->> '$.organizer.name' LIKE 'club cabana recreations%'
    OR event_json ->> '$.organizer.name' LIKE 'fun world and resorts%'
    OR event_json ->> '$.organizer.name' LIKE 'jus jumpin%'
    OR event_json ->> '$.organizer.name' LIKE 'happy kydz%'
    OR event_json ->> '$.organizer.name' LIKE 'zippy equine%'
    OR event_json ->> '$.organizer.name' LIKE 'furyroad rc club%'
    OR event_json ->> '$.organizer.name' LIKE 'tapana entertainment%'
  );


-- Tag Artzo Events as ARTZO from the domain artzo.in
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'ARTZO')
  )
WHERE
  url LIKE '%artzo.in%';

-- BIC hosts shows it never lists on its own calendar, like plays sold on BookMyShow
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'BIC')
  )
WHERE
  lower(event_json ->> '$.location.name') LIKE '%bangalore international cent%'
  AND event_json ->> '$.keywords' NOT LIKE '%"BIC"%';


-- Real Estate events
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'BUSINESS')
  )
WHERE
  lower(event_json ->> '$.organizer.name') IN (
    -- Real Estate events
    'address advisors',
    -- Investment events
    'adamant ventures',
    -- education consulting
    'indian school of business',
    -- Investment events
    'invest in the usa (iiusa)',
     -- 🌟 India’s Premium Travel & Tourism Exhibition 🌟
    'india international travel mart',
    -- Real Estate events
    'hj real estates',
    -- education consulting
    'access mba',
    -- Business networking events
    'mohit sureka &amp; company',
    -- Orthodontic Conference
    '58th ioc bengaluru',
    -- Business networking events
    'trescon sd',
    -- Real Estate events
    'adrez advisors private limited',
    -- Photoshoots
    'arpit mudgal',
    -- Indian Travel Expo 2024
    'asian arab trade chamber of commerce',
    -- Property Expo
    'brandland advertising pvt ltd',
    -- Marketing business events
    'brightside online solutions',
    -- student business events
    'dtorr',
    -- education consulting
    'global tree careers private limited',
    'global tree',
    -- some confusingly described business events
    'mridu jhangiani',
    -- some investment learning events
    'walnut knowledge solutions private limited',
    -- indian startup events
    'z p enterprises',
    -- education consulting
    'upgrad abroad',
    -- Symposiums: https://allevents.in/org/charista-foundation/19674185
    'charista foundation',
    -- Educational long-workshops
    'etg career labs private limited',
    -- https://allevents.in/org/startup-synerz/25263240
    'startup synerz',
    -- https://startupparty.in/
    'startupparty',
    -- Some silly workshops
    'institute of product leadership (adaptive marketing solutions pvt ltd)',
    -- Laser Hair Reduction sessions are not events
    'reflection facethetics bengaluru',
    'seed global education',
    'etg career labs private limited',
    -- Startup meetups and pitches
    'cedat',
    -- Study abroad fairs
    'career gyan',
    -- Trade shows and summits
    'asia jewels show',
    'apparel resources pvt. ltd.',
    'intoaec',
    'world ai summit 2026',
    'happiest health systems private limited',
    -- Shopping exhibitions
    'maya bazaar',
    'brilarte media and marketing',
    'house of indiexpo',
    -- Finance, branding and founder sessions
    'stockgro',
    'creator chart',
    'business beyond usual - think & build hours'
  )
  OR lower(event_json ->> '$.organizer.name') LIKE '%exhibition%'
  OR event_json ->> '$.name' LIKE '%lifestyle exhibition%'
  OR event_json ->> '$.name' LIKE '%study abroad%'
  OR event_json ->> '$.name' LIKE '%certification training%'
  -- Lists one course in 700 cities, with a list of organizers that dodges the names above
  OR event_json ->> '$.organizer' LIKE '%Lean Education Inc%'
  OR event_json ->> '$.name' LIKE '%education fair%'
  OR (
    -- Hustle Business Venue in HSR
    event_json ->> '$.location' LIKE '%hustlehub%'
    OR event_json ->> '$.location' LIKE '%karnataka trade promo%'
  )
  OR (
    -- Networking Meetups are BUSINESS events
    url LIKE '%network-meetup%'
    OR url LIKE '%networking-meetup%'
    OR url LIKE '%networking-meet%'
    OR url LIKE '%business-networking%'
    OR url LIKE '%virtual-hackathon%'
    OR url LIKE '%founders-investors%'
    OR url LIKE '%property-expo%'
    OR url LIKE '%property-expo%'
    OR url LIKE '%agentic-ai%'
    OR url LIKE '%ai-workshop%'
    OR url LIKE '%ai-master%'
    OR url LIKE '%entrepreneur-forum%'
    OR url LIKE '%-founders-%'
    OR url LIKE '%startups-club%'
    -- Allevents tags them as business events
    OR event_json ->> '$.keywords' LIKE 'business event'
    -- https://www.skillboxes.com/events?tagId=VjMrZ01TaHJGcHdnZU9MV1RldVpQdz09
    -- As well as District
    OR event_json ->> '$.keywords' LIKE '%Conference%'
    -- karnataka trade promotion organization 
    -- https://ktpo.karnataka.gov.in/english
    OR event_json ->> '$.keywords' LIKE '%KTPO%'
    -- Marathi Connect's monthly professionals conference
    OR lower(event_json ->> '$.organizer.name') LIKE 'bangalore marathi%'
    -- Company conferences, like Groww Next
    OR lower(event_json ->> '$.organizer.name') LIKE 'billionbrains%'
    OR (
      url LIKE '%in.bookmyshow.com%'
      AND (
        event_json ->> '$.name' LIKE '%conference%'
        OR event_json ->> '$.name' LIKE '%design thinking bootcamp%'
        OR event_json ->> '$.name' LIKE 'sociometry for teams%'
      )
    )
  );


-- organizer = Games Lab, title contains "Board" or "Mafia" or "Game Night", tag as GAMES/BOARDGAMES
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'GAMES/BOARDGAMES')
  )
WHERE
  event_json ->> '$.organizer.name' LIKE 'Games Lab'
  AND (
    event_json ->> '$.name' LIKE '%Board%'
    OR event_json ->> '$.name' LIKE '%Mafia%'
    OR event_json ->> '$.name' LIKE '%Game Night%'
  );

UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'UNDERLINE')
  )
WHERE
  event_json ->> '$.organizer.name' LIKE 'Underline Center'
  AND event_json->'$.keywords' NOT LIKE '%underline%'
;


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.@type',
    'ScreeningEvent'
  )
WHERE
  
  event_json ->> '$.name' LIKE '%movie under the stars%'
  OR  event_json ->> '$.name' LIKE '%sunset cinema%';


-- Too many Navratri nights (dandiya, garba), so we tag them out, but keep dance lessons and kids' events.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'DANDIYA')
  )
WHERE
  (
    event_json LIKE '%dandiya%'
    OR event_json ->> '$.name' LIKE '%dhandiya%'
    OR event_json ->> '$.name' LIKE '%garba%'
    OR event_json ->> '$.name' LIKE '%navratri%'
    OR event_json ->> '$.name' LIKE '%navaratri%'
    OR event_json ->> '$.name' LIKE '%navartri%'
    OR event_json ->> '$.name' LIKE '%rock n dhol%'
  )
  AND event_json ->> '$.name' NOT LIKE '%workshop%'
  AND event_json ->> '$.name' NOT LIKE '% class'
  AND event_json ->> '$.name' NOT LIKE '% class %'
  AND event_json ->> '$.name' NOT LIKE '%classes%'
  AND event_json ->> '$.name' NOT LIKE '%lesson%'
  AND event_json ->> '$.@type' != 'EducationEvent'
  AND event_json NOT LIKE '%playdate%';

-- Durga Puja pandals and celebrations
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  event_json LIKE '%durga puj%'
  OR event_json LIKE '%durga pooj%'
  OR event_json ->> '$.name' LIKE '%durgotsav%'
  OR event_json ->> '$.name' LIKE '%durga utsav%'
  OR event_json ->> '$.name' LIKE '%pujo%';


-- Low Quality drinking focused events
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  event_json ->> '$.description' LIKE '%get sloshed%'
  OR event_json ->> '$.description' LIKE '%magic mocktails%'
  OR event_json ->> '$.keywords' LIKE '%tipsy%'
  -- The Venue has very bad reviews on Google Maps
  -- Even for their flagship shows
  -- https://maps.app.goo.gl/QHP67KA728ucAysj7
  OR event_json ->> '$.location' LIKE '%ignite super club%'
  -- Low Quality events: https://allevents.in/org/bengaluru-pub-crawlers/25174916#
  OR event_json ->> '$.organizer.name' LIKE '%bengaluru pub crawlers%'
  ;


-- Regular Clubbing nights are not noteworthy events
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  event_json ->> '$.name' LIKE '%ladies night%'
  OR event_json ->> '$.keywords' LIKE '%ladies night%'
  OR event_json ->> '$.description' LIKE '%ladies night%'
  OR event_json ->> '$.description' LIKE '%dj night%'
  -- Secret Story Indiranagar
  OR event_json ->> '$.description' LIKE '%ladies & models night%'
  OR event_json ->> '$.name' LIKE '%ladies thursday%'
  OR event_json ->> '$.description' LIKE '%bolly tech night%'
  OR event_json ->> '$.description' LIKE '%wild west friday%'
  OR event_json ->> '$.description' LIKE '%punjabi night%'
  OR event_json ->> '$.name' LIKE '%rock bottom monday%'
  OR event_json ->> '$.name' LIKE '%bollywood night%'
  OR event_json ->> '$.keywords' LIKE '%bollywood night%'
  OR event_json ->> '$.keywords' LIKE '%techno%'
  OR event_json ->> '$.name' LIKE '%bollywood bash%'
  OR event_json ->> '$.name' LIKE '%monsoon monday%'
  OR event_json ->> '$.name' LIKE '%pub crawl%'
  OR event_json ->> '$.name' LIKE '%episode monday%'
  OR event_json ->> '$.name' LIKE '%worth it monday%'
  OR event_json ->> '$.name' LIKE '%tashan tuesday%'
  OR event_json ->> '$.name' LIKE '%tashn tuesday%'
  OR event_json ->> '$.name' LIKE '%tease tuesday%'
  OR event_json ->> '$.name' LIKE '%mix bag wednesday%'
  OR event_json ->> '$.name' LIKE '%mixbag wednesday%'
  OR event_json ->> '$.name' LIKE '%tgif friday%'
  OR event_json ->> '$.name' LIKE '%navrang navratri%'
  OR event_json ->> '$.name' LIKE '%techno terrace%' -- indigo xp
  OR event_json ->> '$.name' LIKE '%athyachari monday%'
  OR event_json ->> '$.organizer.name' LIKE 'vro hospitality' -- highape music nights
  OR event_json ->> '$.organizer.name' LIKE 'avikk hospitality llp'
  OR event_json ->> '$.organizer.name' LIKE '%vnh events%'
  OR event_json ->> '$.organizer.name' LIKE '%miami entertainment%'
  OR event_json ->> '$.organizer.name' LIKE '%sd events%'
  OR event_json ->> '$.keywords' LIKE '%vro hospitality%'
  OR event_json ->> '$.keywords' LIKE '%OIEPL%' -- Gold Rush Brews
  -- Gaming Arcade ticket sales are not events
  OR event_json ->> '$.keywords' LIKE '%The Grid - Gaming Arena%'
  OR event_json ->> '$.keywords' LIKE '%The Grid-Bowling%'
  OR event_json ->> '$.organizer.name' LIKE 'hex entertainment llp' -- Also The Grid
  OR event_json LIKE '%deck-gigs%' -- SkyDeck gigs
  -- Stranger Meets
  OR event_json ->> '$.organizer.name' LIKE 'caridia official'
  OR url LIKE '%tuesday-lets-party%'
  OR url LIKE '%dinner-with-strangers%'
  OR event_json->>'$.organizer.name' LIKE 'VOYAGIO' -- Urbanaut Stranger meets
  -- Club and DJ night promoters, mostly on HighApe
  OR lower(event_json ->> '$.organizer.name') IN (
    'toca', 'toca brigade', 'nighthype entertainments', 'atabb apromotions',
    'rajata hospitality llp', 'urban ns events', 'brick & brew', 'hoot growth',
    'hoot craftwork 2.0', 'sky high entertainment', 'namma vibes',
    'jayasimha events', 'weapon entertainment', 'nitecrush events',
    'shane events', 'bollybox events', 'dj guroove', 'aqua fire events',
    'richboyz', 'hyp3 nightclub', 'gulp - pub | bar | restaurant',
    'hello foodie', 'meghraj entertainment', 'centigrade india', 'reboot the pub'
  )
  -- Club venues
  OR event_json ->> '$.location.name' LIKE '%budbee%'
  OR event_json ->> '$.location.name' LIKE '%sugar factory%'
  OR event_json ->> '$.location.name' LIKE '%badmaash%'
  OR event_json ->> '$.location.name' LIKE '%hyp3%'
  OR event_json ->> '$.location.name' LIKE '%hydra club%'
  OR event_json ->> '$.location.name' LIKE '%house of dopamine%'
  OR event_json ->> '$.location.name' LIKE '%sunburn union%'
  OR event_json ->> '$.location.name' LIKE 'blurred%'
  OR event_json ->> '$.location.name' LIKE 'drava%'
  OR event_json ->> '$.location.name' LIKE 'hungry hippie%'
  OR event_json ->> '$.location.name' LIKE 'queen - the club%'
  OR event_json ->> '$.location.name' LIKE 'nolimmits%'
  OR event_json ->> '$.location.name' LIKE 'rizz pub%'
  OR event_json ->> '$.location.name' LIKE 'glorify pub%'
  OR event_json ->> '$.location.name' LIKE 'magique%'
  OR event_json ->> '$.location.name' LIKE 'atlantis, hsr%'
  OR event_json ->> '$.description' LIKE '%djs spinning%'
  -- Arena shows are concerts, not club nights
  OR (
    (event_json ->> '$.name' LIKE '%ft dj%' OR event_json ->> '$.name' LIKE '%ft. dj%')
    AND event_json ->> '$.name' NOT LIKE '%arena%'
  )
  OR event_json ->> '$.name' LIKE 'dj %'
  OR event_json ->> '$.name' LIKE '%dj night%'
  OR event_json ->> '$.name' LIKE '%dj party%'
  OR (
    event_json ->> '$.name' LIKE '%karaoke%'
    AND (url LIKE '%highape.com%' OR url LIKE '%allevents.in%' OR url LIKE '%district.in%' OR url LIKE '%skillboxes.com%')
  )
  OR event_json ->> '$.name' LIKE '%theme night%'
  OR event_json ->> '$.name' LIKE '%theme party%'
  OR event_json ->> '$.name' LIKE '%tamil night%'
  OR event_json ->> '$.name' LIKE '%bollytech%'
  OR event_json ->> '$.name' LIKE '%bollyholly%'
  OR event_json ->> '$.name' LIKE '%bhangra rave%'
  OR event_json ->> '$.name' LIKE '%tipsy%'
  OR event_json ->> '$.name' LIKE '%ladies%night%'
  OR event_json ->> '$.name' LIKE '%sherlock nights%'
;


-- Mixers, venue ads and restaurant/pub promotions
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  event_json ->> '$.name' LIKE '%social mixer%'
  OR event_json ->> '$.name' LIKE '%social meetup%'
  OR event_json ->> '$.name' LIKE '%travellers meetup%'
  OR event_json ->> '$.name' LIKE '%traveler''s meetup%'
  OR event_json ->> '$.name' LIKE '%sunday social%'
  OR event_json ->> '$.name' LIKE '%sundown socials%'
  OR event_json ->> '$.name' LIKE '%pitch & pair%'
  -- Venue and activity ads, not events
  OR lower(event_json ->> '$.organizer.name') IN ('play arena', 'kanto aerosports')
  OR event_json ->> '$.name' LIKE '%rage therapy%'
  OR event_json ->> '$.name' LIKE '%photo shoot%'
  OR event_json ->> '$.name' LIKE '%photoshoot%'
  OR event_json ->> '$.name' LIKE '%klaydate%'
  -- Pub and restaurant promotions
  OR event_json ->> '$.name' LIKE '%oktoberfest%'
  OR event_json ->> '$.name' LIKE '%milltober%'
  OR event_json ->> '$.name' LIKE '%raise a stein%'
  OR event_json ->> '$.name' LIKE '%cake buffet%'
  OR event_json ->> '$.name' LIKE '%big brunch%'
  OR lower(event_json ->> '$.organizer.name') = 'old mill brewing co.'
  -- Chianti lists the same set dinner at each outlet
  OR lower(event_json ->> '$.organizer.name') = 'grateful bread hospitality private limited'
  OR event_json ->> '$.name' LIKE '%candlelight dinner%'
  -- BLR Brewing Co. lists date-night set menus at each outlet
  OR lower(event_json ->> '$.organizer.name') = 'blr restaurants private limited'
  OR event_json ->> '$.name' LIKE '%table for 2%'
  OR event_json ->> '$.location.name' LIKE '%doubletree by hilton%'
  OR event_json ->> '$.location.name' LIKE '1882 restaurant%'
  -- Hotels and pub groups list brunches, set meals and bar nights
  OR lower(event_json ->> '$.organizer.name') LIKE 'chalet hotels%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'nitesh residency hotels%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'sherlocks pubs%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'byg ventures%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'cheers hospitality%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'kick off kitchens%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'hyphening marketing%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'deluxe caterers%'
  OR lower(event_json ->> '$.organizer.name') LIKE 'culinaryquest%'
  OR (
    event_json ->> '$.name' LIKE '%brunch%'
    AND (
      url LIKE '%district.in/%'
      OR url LIKE 'https://in.bookmyshow.com/%'
      OR url LIKE '%highape.com/%'
      OR url LIKE 'https://allevents.in/%'
    )
    AND event_json ->> '$.name' NOT LIKE '%yoga%'
    AND event_json ->> '$.name' NOT LIKE '%workshop%'
    AND event_json ->> '$.name' NOT LIKE '%stories%'
    AND event_json ->> '$.name' NOT LIKE '%kid%'
  )
  -- Free or unpriced Hard Rock nights are music to drink to; ticketed gigs stay
  OR (
    (
      lower(event_json ->> '$.location.name') LIKE 'hard rock cafe%'
      OR lower(event_json ->> '$.location.name') LIKE 'hardrock cafe%'
    )
    AND (
      event_json ->> '$.keywords' LIKE '%"FREE"%'
      OR (
        event_json ->> '$.keywords' NOT LIKE '%"BUDGET"%'
        AND event_json ->> '$.keywords' NOT LIKE '%"PRICEY"%'
      )
    )
  )
  OR lower(event_json ->> '$.location.name') LIKE 'native bar%'
  -- Shop and service ads posing as events
  OR lower(event_json ->> '$.organizer.name') LIKE 'bini designer boutique%'
  OR lower(event_json ->> '$.name') LIKE 'bini designer boutique%'
  OR lower(event_json ->> '$.organizer.name') = 'north indian pandit in bangalore'
  -- Sing-along nights, stranger socials and paid assessment camps
  OR (
    event_json ->> '$.name' LIKE '%jamming%'
    AND event_json ->> '$.name' NOT LIKE '%workshop%'
    AND event_json ->> '$.name' NOT LIKE '%poetry%'
  )
  OR event_json ->> '$.name' LIKE 'blend in:%'
  OR lower(event_json ->> '$.organizer.name') LIKE '%hearing and speech%'
  -- Bloom hosts good shows, but also a craft menu
  OR (
    event_json ->> '$.location.name' LIKE 'bloom %'
    AND (
      event_json ->> '$.name' LIKE '%hobby ghar%'
      OR event_json ->> '$.name' LIKE '%painting%'
      OR event_json ->> '$.name' LIKE '%resin%'
      OR event_json ->> '$.name' LIKE '%crochet%'
      OR event_json ->> '$.name' LIKE '%candle%'
      OR event_json ->> '$.name' LIKE '%clay%'
      OR event_json ->> '$.name' LIKE '%texture%'
      OR event_json ->> '$.name' LIKE '%soap%'
    )
  )
;


-- Chain cafes and craft studios rerun one workshop catalogue at every outlet
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  (
    event_json ->> '$.location.name' LIKE 'third wave coffee%'
    OR event_json ->> '$.location.name' LIKE 'starbucks%'
    OR event_json ->> '$.location.name' LIKE 'costa coffee%'
    OR event_json ->> '$.location.name' LIKE 'tim hortons%'
    OR event_json ->> '$.location.name' LIKE 'cafe coffee day%'
    OR event_json ->> '$.location.name' LIKE 'cafe de verde%'
    OR event_json ->> '$.location.name' LIKE 'casa fresco%'
    OR event_json ->> '$.location.name' LIKE 'smoor%'
    OR event_json ->> '$.location.name' LIKE 'the rendezvous%'
    OR event_json ->> '$.location.name' LIKE 'kesari%'
    OR event_json ->> '$.location.name' LIKE 'tealogy%'
    OR event_json ->> '$.location.name' LIKE 'boba tree%'
    OR event_json ->> '$.location.name' LIKE 'hobby ghar%'
    OR event_json ->> '$.location.name' LIKE 'fabrizo%'
    OR event_json ->> '$.location.name' LIKE 'know how%'
    OR event_json ->> '$.location.name' LIKE 'storyzone%'
    OR event_json ->> '$.location.name' LIKE 'espressoulster%'
    OR event_json ->> '$.location.name' LIKE 'dialogues cafe%'
    OR event_json ->> '$.location.name' LIKE 'thirdspace%'
    OR event_json ->> '$.location.name' LIKE 'uru %'
    OR event_json ->> '$.location.name' LIKE '% social: bengaluru%'
    -- The same craft set toured across bars
    OR event_json ->> '$.name' LIKE 'trinket tray workshop%'
    OR event_json ->> '$.name' LIKE '%bedazzl%'
    OR event_json ->> '$.name' LIKE 'sip and clay%'
  )
  AND event_json ->> '$.name' NOT LIKE '%botc%'
  AND event_json ->> '$.name' NOT LIKE '%blood on the clock%'
  AND event_json ->> '$.name' NOT LIKE '%mafia%'
  AND event_json ->> '$.name' NOT LIKE '%deduction%'
  AND event_json ->> '$.name' NOT LIKE '%deception%'
  AND event_json ->> '$.name' NOT LIKE '%board game%'
  AND event_json ->> '$.name' NOT LIKE '%boardgame%'
  AND event_json ->> '$.name' NOT LIKE '%traitors%'
  AND event_json ->> '$.name' NOT LIKE '%chess%'
  AND event_json ->> '$.name' NOT LIKE '%open mic%'
  AND event_json ->> '$.name' NOT LIKE '%jam%'
  AND event_json ->> '$.name' NOT LIKE '%library%'
  AND event_json ->> '$.name' NOT LIKE '%charcha%'
  AND event_json ->> '$.name' NOT LIKE '%talk%'
  AND event_json ->> '$.name' NOT LIKE '%listening%'
  AND event_json ->> '$.name' NOT LIKE '%science%'
  AND event_json ->> '$.name' NOT LIKE '%poetry%'
  AND event_json ->> '$.name' NOT LIKE '%storytelling%'
  AND event_json ->> '$.name' NOT LIKE '%writing%';


-- Secret Story music nights
-- THRIFTY-X is a shady event organizer
-- Stranger Meets are events, but meh https://district.in/search?q=Thrifty
-- They also host dance workshops in fast food places :/
-- And double book events at the same venue to get more visibility
-- https://district.in/thrifty-x-bachata-bangalore-sep29-2024/event
-- https://district.in/thrifty-x-salsa-bangalore-sep29-2024/event
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  url LIKE '%thrifty-x-%'
  OR event_json ->> '$.organizer.name' LIKE '%Event Navigator%'
  OR event_json ->> '$.organizer.name' LIKE '%Bubblegum Circle%';

UPDATE events SET 
  event_json = json_replace(
    event_json,
    '$.@type',
    'LiteraryEvent'
  )
WHERE
  event_json ->> '$.name' LIKE '%dialogues with books%'
  OR event_json ->> '$.name' LIKE '%Broke Bibliophiles%';



-- Book clubs, launches and readings, wherever they are listed
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'BOOKS')
  )
WHERE
  event_json ->> '$.name' LIKE '%book club%'
  OR event_json ->> '$.name' LIKE '%book launch%'
  OR event_json ->> '$.name' LIKE '%book discussion%'
  OR event_json ->> '$.name' LIKE '%book reading%'
  OR event_json ->> '$.name' LIKE '%reading session%'
  OR event_json ->> '$.name' LIKE '%silent reading%'
  OR event_json ->> '$.name' LIKE '%readers%'
  OR event_json ->> '$.name' LIKE '%meet the author%'
  OR event_json ->> '$.name' LIKE '%bibliophile%'
  OR event_json ->> '$.name' LIKE '%dialogues with books%';


-- I host Puzzled Pint BLR, and it is a 100% certified quality event.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'CURATED')
  )
WHERE
  url LIKE '%puzzled-pint-bangalore%';

-- HSR Meetups is scraped from meetup.com, skip the allevents copies
DELETE FROM events
WHERE
  url LIKE 'https://allevents.in/%'
  AND event_json ->> '$.organizer.url' LIKE '%allevents.in/org/hsr-meetups/%';

UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'HSRMEETUPS')
  )
WHERE
  event_json ->> '$.organizer.name' LIKE 'HSR meetups'
  AND NOT EXISTS (
    SELECT 1 FROM json_each(event_json -> '$.keywords')
    WHERE value = 'HSRMEETUPS'
  );

UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'CURATED')
  )
WHERE
  event_json -> '$.keywords' LIKE '%"HSRMEETUPS"%'
  AND (
    event_json ->> '$.name' LIKE '%board%gam%'
    OR event_json ->> '$.description' LIKE '%board%gam%'
  );


-- Tag location as HSR
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'HSR')
  )
WHERE
  event_json LIKE '%HSR%';


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'KORAMANGALA'
    )
  )
WHERE
  event_json LIKE '%koramangala%';


-- We combine Domlur and Indiranagar
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'INDIRANAGAR'
    )
  )
WHERE
  (
    event_json LIKE '%domlur%'
    OR event_json LIKE '%indiranagar%'
    OR event_json LIKE '%old airport road%'
    OR event_json ->> '$.location' LIKE '%hal 3rd stage%'
  );


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'JAYANAGAR')
  )
WHERE
-- Avoid matching Vijayanagar
  event_json LIKE '% jayanagar%'
  OR event_json ->> '$.location' LIKE '%"jayanagar%'
  OR event_json ->> '$.location' LIKE '%ashoka pillar%';


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'JPNAGAR')
  )
WHERE
  event_json ->> '$.location' LIKE '%jp nagar%'
  OR event_json ->> '$.location' LIKE '%j p nagar%'
  OR event_json ->> '$.location' LIKE '%j. p. nagar%'
  OR event_json ->> '$.location' LIKE '%j. p nagar%'
  OR event_json ->> '$.location' LIKE '%j.p nagar%';


-- WHITEFIELD covers most of East Bangalore
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'WHITEFIELD')
  )
WHERE
  event_json ->> '$.location' LIKE '%whitefield%'
  OR event_json ->> '$.location' LIKE '%brookefield%'
  OR event_json ->> '$.location' LIKE '%brookfield%'
  OR event_json ->> '$.location' LIKE '%marathahalli%'
  OR event_json ->> '$.location' LIKE '%mahadevapura%'
  OR event_json ->> '$.location' LIKE '%k r puram%'
  OR event_json ->> '$.location' LIKE '%kr puram%'
  OR event_json ->> '$.location' LIKE '%varthur%'
  OR event_json ->> '$.location' LIKE '%kundalahalli%'
  OR event_json ->> '$.location' LIKE '%kadugodi%'
  OR event_json ->> '$.location' LIKE '%itpl%'
  OR event_json ->> '$.location' LIKE '%hoodi%'
  OR event_json ->> '$.location' LIKE '%panathur%'
  OR event_json ->> '$.location' LIKE '%kadubeesanahalli%';


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'JAKKUR')
  )
WHERE
  event_json ->> '$.location' LIKE '%jakkur%';


UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'HEBBAL')
  )
WHERE
  event_json ->> '$.location' LIKE '%HEBBAL%'
  -- Science Gallery also runs programmes away from the gallery
  OR (
    event_json ->> '$.keywords' LIKE '%"SCIGALLERY%'
    AND event_json ->> '$.location.name' LIKE '%science gallery%'
  );


-- CBD
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'CBD')
  )
WHERE
  (
    event_json ->> '$.location' LIKE '%1 mg%'
    OR event_json ->> '$.location' LIKE '%mg road%'
    OR event_json ->> '$.location' LIKE '%residency road%'
    OR event_json ->> '$.location' LIKE '%residency rd%'
    OR event_json ->> '$.location' LIKE '%mahatma gandhi road%'
    OR event_json ->> '$.location' LIKE '%jayamahal%'
    OR event_json ->> '$.location' LIKE '%ashok nagar%'
    OR event_json ->> '$.location' LIKE '%churchstreet%'
    OR event_json ->> '$.location' LIKE '%church street%'
    OR event_json ->> '$.location' LIKE '%cubbon park%'
    OR event_json ->> '$.location' LIKE '%church st%'
    OR event_json ->> '$.location' LIKE '%lavelle road%'
    OR event_json ->> '$.location' LIKE '%lavelle rd%'
    OR event_json ->> '$.location' LIKE '%museum road%'
    OR event_json ->> '$.location' LIKE '%museum rd%'
    OR event_json ->> '$.location' LIKE '%ashok nagar%'
    OR event_json ->> '$.location' LIKE '%shivaji nagar%'
    OR event_json ->> '$.location' LIKE '%st mark''s road%'
    OR event_json ->> '$.location' LIKE '%st mark road%'
    OR event_json ->> '$.location' LIKE '%st.mark road%'
    OR event_json ->> '$.location' LIKE '%st.mark''s road%'
    OR event_json ->> '$.location' LIKE '%st marks road%'
    OR event_json ->> '$.location' LIKE '%shanthala nagar%'
    OR event_json ->> '$.location' LIKE '%shanti nagar%'
    OR event_json ->> '$.location' LIKE '%shantinagar%'
    OR event_json ->> '$.location' LIKE '%shanthi nagar%'
    OR event_json ->> '$.location' LIKE '%shanthinagar%'
    OR event_json ->> '$.location' LIKE '%kasturba%'
    OR event_json ->> '$.location' LIKE '%ulsoor%'
    OR event_json ->> '$.location' LIKE '%halasuru%'
    OR event_json ->> '$.location' LIKE '%vasanth nagar%'
    OR event_json ->> '$.location' LIKE '%cox town%'
    OR event_json ->> '$.location' LIKE '%cooke town%'
    OR event_json ->> '$.location' LIKE '%frazer town%'
    OR event_json ->> '$.location' LIKE '%richards town%'
    -- The university has multiple colleges and campuses
    -- But most are near or within CBD
    OR event_json ->> '$.location' LIKE '%st. joseph''s%'
  );


-- Electronic City
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'ECITY')
  )
WHERE
  (
    event_json ->> '$.location' LIKE '%electronic city%'
    OR event_json ->> '$.location' LIKE '%e-city%'
    OR event_json ->> '$.location' LIKE '%electroniccity%'
    OR event_json ->> '$.location' LIKE '%electronic-city%'
  );


-- NORTHBLR only claims events no other area has
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'NORTHBLR')
  )
WHERE
  NOT EXISTS (
    SELECT 1 FROM json_each(event_json -> '$.keywords')
    WHERE value IN ('CBD', 'HSR', 'INDIRANAGAR', 'JAYANAGAR', 'JPNAGAR', 'KORAMANGALA', 'WHITEFIELD')
  )
  AND (
    event_json ->> '$.keywords' LIKE '%"HEBBAL"%'
    OR event_json ->> '$.keywords' LIKE '%"JAKKUR"%'
    OR event_json ->> '$.location' LIKE '%rt nagar%'
    OR event_json ->> '$.location' LIKE '%kalyan nagar%'
    OR event_json ->> '$.location' LIKE '%hrbr layout%'
    OR event_json ->> '$.location' LIKE '%hbr layout%'
    OR event_json ->> '$.location' LIKE '%hennur%'
    OR event_json ->> '$.location' LIKE '%sahakar nagar%'
    OR event_json ->> '$.location' LIKE '%yelahanka%'
    OR event_json ->> '$.location' LIKE '%thanisandra%'
    OR event_json ->> '$.location' LIKE '%manyata%'
    OR event_json ->> '$.location' LIKE '%kammanahalli%'
    OR event_json ->> '$.location' LIKE '%banaswadi%'
    OR event_json ->> '$.location' LIKE '%sanjay%nagar%'
    OR event_json ->> '$.location' LIKE '%vidyaranyapura%'
  );


-- Venues still to be announced, or only named as the city, carry made-up coordinates
UPDATE events
SET
  event_json = json_remove(event_json, '$.location.geo')
WHERE
  json_type(event_json, '$.location') = 'object'
  AND (
    event_json ->> '$.location.name' LIKE '%to be announced%'
    OR event_json ->> '$.location.name' LIKE '%to be decided%'
    OR lower(event_json ->> '$.location.name') IN ('tba', 'tbd', 'venue tba', 'venue tbd')
    OR lower(trim(event_json ->> '$.location.name')) IN ('bengaluru', 'bangalore')
    OR (
      round(event_json ->> '$.location.geo.latitude', 4) = 12.9629
      AND round(event_json ->> '$.location.geo.longitude', 4) = 77.5775
    )
  );


-- Pin venues whose sources carry no coordinates, so listings share one point
WITH
  venue(pattern, lat, lng) AS (
    VALUES
      ('bangalore international cent%', 12.9666826, 77.6352903),
      ('%science gallery bengaluru', 13.025262, 77.5849359),
      ('lavonne academy', 12.966835, 77.636901),
      ('hive club, thanisandra', 13.061936, 77.635726),
      ('sufc, ulsoor', 12.98173, 77.614347),
      ('cubbon park', 12.974253, 77.592191),
      ('rush arena', 13.003556, 77.626499),
      ('st. joseph''s arts and science college', 12.962879, 77.5968),
      ('the shri ram universal school, jakkur', 13.088071, 77.624833),
      ('adidas store indiranagar', 12.964732, 77.641907),
      ('hsr agara lake%', 12.920174, 77.641824)
  ),
  pin(id, lat, lng) AS (
    SELECT events.rowid, lat, lng FROM events, venue
    WHERE
      json_type(event_json, '$.location') = 'object'
      AND event_json ->> '$.location.name' LIKE pattern
  )
UPDATE events
SET
  event_json = json_set(
    event_json,
    '$.location.geo',
    json_object(
      '@type', 'GeoCoordinates',
      'latitude', (SELECT lat FROM pin WHERE id = events.rowid),
      'longitude', (SELECT lng FROM pin WHERE id = events.rowid)
    )
  )
WHERE
  rowid IN (SELECT id FROM pin);


-- Events no address rule placed fall back to rough boxes on coordinates
WITH
  area(tag, south, west, north, east) AS (
    VALUES
      ('CBD', 12.960, 77.575, 13.012, 77.625),
      ('INDIRANAGAR', 12.955, 77.625, 12.995, 77.665),
      ('KORAMANGALA', 12.920, 77.605, 12.955, 77.640),
      ('HSR', 12.895, 77.630, 12.920, 77.665),
      ('JAYANAGAR', 12.915, 77.578, 12.945, 77.605),
      ('JPNAGAR', 12.865, 77.565, 12.915, 77.605),
      ('WHITEFIELD', 12.940, 77.665, 13.035, 77.780),
      ('NORTHBLR', 13.012, 77.565, 13.150, 77.665)
  ),
  point(id, lat, lng) AS (
    SELECT
      rowid,
      CAST(coalesce(event_json ->> '$.location.geo.latitude', event_json ->> '$.location.latitude') AS REAL),
      CAST(coalesce(event_json ->> '$.location.geo.longitude', event_json ->> '$.location.longitude') AS REAL)
    FROM events
  ),
  spot(id, tag) AS (
    SELECT id, tag FROM point, area
    WHERE
      lat BETWEEN south AND north
      AND lng BETWEEN west AND east
      -- Geocoders put a bare "Bengaluru" on these city centres
      AND NOT (round(lat, 3) = 12.972 AND round(lng, 3) = 77.595)
      AND NOT (round(lat, 3) = 12.963 AND round(lng, 3) = 77.578)
  )
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      (SELECT tag FROM spot WHERE id = events.rowid)
    )
  )
WHERE
  rowid IN (SELECT id FROM spot)
  AND NOT EXISTS (
    SELECT 1 FROM json_each(event_json -> '$.keywords')
    WHERE value IN ('CBD', 'HSR', 'INDIRANAGAR', 'JAYANAGAR', 'JPNAGAR', 'KORAMANGALA', 'WHITEFIELD', 'NORTHBLR')
  );


-- Multi-day BSF events are marked as BSF/MULTIDAY
-- so they can be excluded in the curated calendar.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'BSF/MULTIDAY'
    )
  )
WHERE
  event_json ->> '$.keywords' LIKE '%BSF%'
  AND substr(event_json ->> '$.startDate', 0, 10) != substr(event_json ->> '$.endDate', 0, 10);


-- Comedy Theater makes duplicate listings for their events
-- That are multiple days long.
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'LOW-QUALITY'
    )
  )
WHERE
  (
    event_json ->> '$.location' LIKE '%comedy theater%'
    -- LVDS multi-day events are courses
    OR event_json ->> '$.location' LIKE '%LVDS%'
    OR url LIKE '%garba-course%'
  )
  AND substr(event_json ->> '$.startDate', 0, 10) != substr(event_json ->> '$.endDate', 0, 10);

-- Mark events where the description includes the words
-- "online session" or "zoom link", or listed online, as ONLINE
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'ONLINE'
    )
  )
WHERE
 event_json ->> '$.description' LIKE '%online session%'
 OR event_json ->> '$.description' LIKE '%zoom link%'
 OR event_json ->> '$.location.name' LIKE 'online%'
 OR event_json ->> '$.location.@type' = 'VirtualLocation'
 OR event_json ->> '$.eventAttendanceMode' LIKE '%OnlineEventAttendanceMode';

-- Everything with a urbanaut.app url and TPCC in capital in the title
-- should be tagged as TPCC
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      'TPCC'
    )
  )
WHERE
  url LIKE '%urbanaut.app%'
  AND event_json ->> '$.name' LIKE '%TPCC%';

-- TPCC events are film screenings, apart from their book readings
UPDATE events
SET
  event_json = json_set(
    event_json,
    '$.@type',
    'ScreeningEvent'
  )
WHERE
  event_json ->> '$.keywords' LIKE '%"TPCC"%'
  AND coalesce(event_json ->> '$.@type', '') != 'LiteraryEvent';

-- HSR Meetups only runs board game and social deduction nights
UPDATE events
SET
  event_json = json_set(event_json, '$.@type', 'SocialEvent')
WHERE
  event_json -> '$.keywords' LIKE '%"HSRMEETUPS"%';

-- Eleven AM Club runs recurring make-and-chat sessions
UPDATE events
SET
  event_json = json_set(event_json, '$.@type', 'SocialEvent')
WHERE
  event_json ->> '$.name' LIKE '%eleven am club%'
  AND coalesce(event_json ->> '$.@type', 'Event') = 'Event';

-- Every copy is -CURATED, so the merged event keeps it
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', '-CURATED')
  )
WHERE event_json ->> '$.name' LIKE '%eleven am club%';

DELETE FROM events WHERE event_json->> '$.location' LIKE '%andhra pradesh%';


-- Update location details for The Humming Tree
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.location.address',
    '763, 100 Feet Rd, HAL 2nd Stage, Appareddipalya, Indiranagar, Bengaluru, Karnataka 560008, India',
    '$.location.geo',
    json('{"@type": "GeoCoordinates", "latitude": 12.9711533, "longitude": 77.6409725}')
  )
WHERE
  lower(event_json ->> '$.location.name') = 'the humming tree'
  OR lower(event_json ->> '$.organizer.name') = 'the humming tree';


-- Mark events in other major Indian cities as NOTINBLR
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'NOTINBLR')
  )
WHERE
  event_json -> '$.keywords' NOT LIKE '%NOTINBLR%'
  -- Agrahara and the Hyderabad highway contain city names, so trust Bengaluru
  AND event_json ->> '$.location' NOT LIKE '%bengaluru%'
  AND event_json ->> '$.location' NOT LIKE '%bangalore%'
  AND (
    event_json ->> '$.location' LIKE '%Mumbai%'
    OR event_json ->> '$.location' LIKE '%Delhi%'
    OR event_json ->> '$.location' LIKE '%Hyderabad%'
    OR event_json ->> '$.location' LIKE '%Ahmedabad%'
    OR event_json ->> '$.location' LIKE '%Chennai%'
    OR event_json ->> '$.location' LIKE '%Kolkata%'
    OR event_json ->> '$.location' LIKE '%Surat%'
    OR event_json ->> '$.location' LIKE '%Pune%'
    OR event_json ->> '$.location' LIKE '%Jaipur%'
    OR event_json ->> '$.location' LIKE '%Lucknow%'
    OR event_json ->> '$.location' LIKE '%Kanpur%'
    OR event_json ->> '$.location' LIKE '%Nagpur%'
    OR event_json ->> '$.location' LIKE '%Indore%'
    OR event_json ->> '$.location' LIKE '%Thane%'
    OR event_json ->> '$.location' LIKE '%Bhopal%'
    OR event_json ->> '$.location' LIKE '%Visakhapatnam%'
    OR event_json ->> '$.location' LIKE '%Patna%'
    OR event_json ->> '$.location' LIKE '%Vadodara%'
    OR event_json ->> '$.location' LIKE '%Ghaziabad%'
    OR event_json ->> '$.location' LIKE '%Ludhiana%'
    OR event_json ->> '$.location' LIKE '%Agra%'
    OR event_json ->> '$.location' LIKE '%Nashik%'
    OR event_json ->> '$.location' LIKE '%Faridabad%'
    OR event_json ->> '$.location' LIKE '%Meerut%'
    OR event_json ->> '$.location' LIKE '%Rajkot%'
    OR event_json ->> '$.location' LIKE '%Varanasi%'
    OR event_json ->> '$.location' LIKE '%Srinagar%'
    OR event_json ->> '$.location' LIKE '%Aurangabad%'
    OR event_json ->> '$.location' LIKE '%Dhanbad%'
    OR event_json ->> '$.location' LIKE '%Amritsar%'
    OR event_json ->> '$.location' LIKE '%Prayagraj%'
    OR event_json ->> '$.location' LIKE '%Howrah%'
    OR event_json ->> '$.location' LIKE '%Ranchi%'
    OR event_json ->> '$.location' LIKE '%Jabalpur%'
    OR event_json ->> '$.location' LIKE '%Gwalior%'
    OR event_json ->> '$.location' LIKE '%Coimbatore%'
    OR event_json ->> '$.location' LIKE '%Vijayawada%'
    OR event_json ->> '$.location' LIKE '%Jodhpur%'
    OR event_json ->> '$.location' LIKE '%Madurai%'
    OR event_json ->> '$.location' LIKE '%Raipur%'
    OR event_json ->> '$.location' LIKE '%Kota%'
    OR event_json ->> '$.location' LIKE '%Bareilly%'
  );


-- Atta Galatta links the wrong Urbanaut page for the Harry Potter
-- discussion, so point it at the right one for dedup to match
UPDATE events
SET
  event_json = json_set(
    event_json,
    '$.sameAs',
    'https://urbanaut.app/spot/lahe-lahe-caravan-presents-harry-potter-book-disc'
  )
WHERE
  url = 'https://attagalatta.com/event_page.php?eventid=EVT2171';


-- Urbanaut lists any host who pays, so the curated calendar skips these via -CURATED
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', '-CURATED')
  )
WHERE
  url LIKE 'https://urbanaut.app/%'
  AND (
    replace(event_json ->> '$.organizer.url', 'https://urbanaut.app/partner/', '') IN (
      -- Craft, cooking and career classes from studios that run them every week
      'aabha', 'canellastudio', 'craftyourlove', 'creator-chart-events', 'firedup',
      'freelancefirst', 'mountainbeekombucha', 'ourbetterplanet', 'primateadvisory',
      'psydex', 'sanctuary-creative-studio2', 'sideways', 'studio-common-roof',
      'foodwize', 'theweddingbluprint',
      -- Wellness and fitness classes
      'awaytobe', 'bandsandcups', 'copperandcloves', 'janpilatesflow',
      'kalari-edge-bangalore', 'pawga', 'wombs', 'zuvalife', 'enabl-life',
      'allform-athlete',
      -- Weekly drop-in sessions at a community space
      'angala',
      -- Restaurant menus and promotions
      'chavadi-native-kitchenn', 'serious-slice', 'thekaavu', 'urbanautexperiences',
      -- Meeting strangers and singles
      'big-nose', 'fightclubindia', 'thirdplace',
      -- School admissions and kids' markets
      'anandischool', 'themerchantsofhappiness'
    )
    -- Set dinners and tastings, unless the menu comes with a show, talk or walk
    OR (
      event_json -> '$.keywords' LIKE '%"Food & drink"%'
      AND event_json -> '$.keywords' NOT LIKE '%"Live GIG"%'
      AND event_json -> '$.keywords' NOT LIKE '%"Music"%'
      AND event_json -> '$.keywords' NOT LIKE '%"Art & culture"%'
      AND event_json -> '$.keywords' NOT LIKE '%"History & heritage"%'
      AND event_json -> '$.keywords' NOT LIKE '%"Festival"%'
      AND event_json -> '$.keywords' NOT LIKE '%"Walking Tour"%'
      AND replace(event_json ->> '$.organizer.url', 'https://urbanaut.app/partner/', '') NOT IN (
        'attagalatta', 'blrdesigncentre', 'pachaak', 'thehummingtree', 'unlecture'
      )
    )
    OR event_json ->> '$.name' LIKE '%with strangers%'
    -- Online sessions
    OR event_json -> '$.keywords' LIKE '%"Virtual"%'
  );

-- A recurring Urbanaut listing shows only its next session on the curated calendar
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', '-CURATED')
  )
WHERE
  url LIKE 'https://urbanaut.app/%'
  AND EXISTS (
    SELECT 1 FROM events earlier
    WHERE earlier.url LIKE 'https://urbanaut.app/%'
      AND earlier.event_json ->> '$.organizer.url' = events.event_json ->> '$.organizer.url'
      AND earlier.event_json ->> '$.name' = events.event_json ->> '$.name'
      AND earlier.event_json ->> '$.startDate' < events.event_json ->> '$.startDate'
  );


-- Diwali parties are house parties for strangers, and Offlyn's party and mixer
-- listings are the same thing; the Offlyn calendar still lists them
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  event_json ->> '$.name' LIKE '%diwali%'
  AND (
    event_json ->> '$.name' LIKE '%house party%'
    OR event_json ->> '$.description' LIKE '%house party%'
    OR (
      url LIKE 'https://offlyn.life/%'
      AND (
        event_json ->> '$.name' LIKE '%party%'
        OR event_json -> '$.keywords' LIKE '%"Party"%'
        OR event_json -> '$.keywords' LIKE '%"Social Mixer"%'
      )
    )
  );

-- Offlyn hosts whose events are only for women
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'WOMEN-ONLY')
  )
WHERE
  event_json ->> '$.organizer.name' IN ('Girly-Verse', 'City Girls Bangalore', 'The Wildflower Circle');

-- Offlyn hosts who run talks, screenings and swaps rather than paid mixers
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'CURATED')
  )
WHERE
  url LIKE 'https://offlyn.life/%'
  AND (
    event_json ->> '$.organizer.name' IN ('Pint of View', 'Swapbook!', 'Useful Philosophy')
    OR event_json ->> '$.organizer.name' LIKE 'the*spark%'
    OR event_json ->> '$.organizer.name' LIKE 'Blr Reader_s Society'
  );

-- BMS attractions run daily sessions, and we only list the planetarium and the music museum
-- The legacy planetarium listing has no sessions, so only the English and Kannada shows come through
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(
      event_json -> '$.keywords',
      '$[#]',
      CASE WHEN lower(event_json ->> '$.location.name') LIKE '%nehru planetarium%' THEN 'PLANETARIUM' ELSE 'IME' END
    )
  )
WHERE
  event_json -> '$.keywords' LIKE '%"BMS-ATTRACTION"%'
  AND (
    lower(event_json ->> '$.location.name') LIKE '%nehru planetarium%'
    OR lower(event_json ->> '$.location.name') LIKE '%indian music experience%'
  );

DELETE FROM events WHERE event_json -> '$.keywords' LIKE '%"BMS-ATTRACTION"%'
  AND event_json -> '$.keywords' NOT LIKE '%"PLANETARIUM"%'
  AND event_json -> '$.keywords' NOT LIKE '%"IME"%';

UPDATE events
SET event_json = json_replace(
  event_json,
  '$.keywords',
  json((SELECT json_group_array(value) FROM json_each(event_json -> '$.keywords') WHERE value != 'BMS-ATTRACTION'))
)
WHERE event_json -> '$.keywords' LIKE '%"BMS-ATTRACTION"%';

-- Curate one English show a week (the 4:30pm one), on a weekday picked by the calendar week so it stays put
-- Week 0 is Monday, week 1 is Tuesday, and so on, wrapping after Friday
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'CURATED')
  )
WHERE
  url LIKE 'https://in.bookmyshow.com/%-english/%'
  AND event_json -> '$.keywords' LIKE '%"PLANETARIUM"%'
  AND substr(event_json ->> '$.startDate', 12, 5) = '16:30'
  AND CAST(strftime('%w', substr(event_json ->> '$.startDate', 1, 10)) AS INTEGER)
    = CAST(strftime('%W', substr(event_json ->> '$.startDate', 1, 10)) AS INTEGER) % 5 + 1;

-- Singles mixers, and paid design thinking bootcamps sold as workshops
UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'LOW-QUALITY')
  )
WHERE
  url LIKE 'https://offlyn.life/%'
  AND event_json -> '$.keywords' LIKE '%"Dating / Singles Mixer"%';

UPDATE events
SET
  event_json = json_replace(
    event_json,
    '$.keywords',
    json_insert(event_json -> '$.keywords', '$[#]', 'BUSINESS')
  )
WHERE
  event_json ->> '$.organizer.name' LIKE '%primate advisory%';


-- Rules above append without checking, so drop repeated tags last
UPDATE events
SET
  event_json = json_set(
    event_json,
    '$.keywords',
    json(
      (
        SELECT json_group_array(value)
        FROM (
          SELECT value FROM json_each(event_json, '$.keywords')
          GROUP BY value ORDER BY min(key)
        )
      )
    )
  )
WHERE
  json_array_length(event_json, '$.keywords') > (
    SELECT count(DISTINCT value) FROM json_each(event_json, '$.keywords')
  );
