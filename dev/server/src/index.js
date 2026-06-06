const app = require("./app");

const port = Number(process.env.SERVER_PORT || 3000);

app.listen(port, () => {
  console.log(`ESIST API listening on ${port}`);
});
