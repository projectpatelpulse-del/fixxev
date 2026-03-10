require('dotenv').config();
const mongoose = require('mongoose');
mongoose.connect(process.env.MONGODB_URI)
.then(async () => {
    const Warehouse = require('./models/Warehouse');
    await Warehouse.deleteOne({ _id: '69afc82a7949c7851f5840c7' });
    console.log('Warehouse deleted');
    process.exit(0);
});
