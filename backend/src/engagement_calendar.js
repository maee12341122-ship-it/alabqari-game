export const utcDate = (value = new Date()) => value.toISOString().slice(0, 10);

export const mondayOfWeek = (value) => {
  const date = new Date(`${value}T00:00:00.000Z`);
  const day = (date.getUTCDay() + 6) % 7;
  date.setUTCDate(date.getUTCDate() - day);
  return date.toISOString().slice(0, 10);
};
