export interface GeoPoint { latitud: number; longitud: number; }

const earthRadiusKm = 6371;
const radians = (degrees: number) => degrees * Math.PI / 180;

export function distanceKm(a: GeoPoint, b: GeoPoint): number {
  const dLat = radians(b.latitud - a.latitud);
  const dLon = radians(b.longitud - a.longitud);
  const lat1 = radians(a.latitud);
  const lat2 = radians(b.latitud);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLon / 2) ** 2;
  return earthRadiusKm * 2 * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}
